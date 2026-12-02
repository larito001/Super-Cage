package workbench

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"reflect"
	"strings"
	"testing"
)

func TestDesktopProjectFolderUsesExplicitLocalGrant(t *testing.T) {
	s := testServer(t)
	s.ready = true
	root, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	if err := s.rememberSharedProject(root); err != nil {
		t.Fatal(err)
	}
	if got, err := s.desktopProjectFolderPath(root); err != nil || got != guestPath(root) {
		t.Fatalf("registered folder: got %q, %v", got, err)
	}
	const route = "/api/input/files/desktop/project-folder"
	body, _ := json.Marshal(map[string]string{"desktop": "default", "workspace": root})
	if w := request(s, "POST", route, s.origin, string(body), true); w.Code != http.StatusForbidden {
		t.Fatal("browser could queue folder", w.Code)
	}
	for _, workspace := range []string{"", s.environmentDir(), clientMountRoot + "/other", root + "-sibling", filepath.Join(root, "..")} {
		body, _ := json.Marshal(map[string]string{"desktop": "default", "workspace": workspace})
		w := desktopRequestForTest(s, "POST", route, body)
		if w.Code != http.StatusBadRequest || !strings.Contains(w.Body.String(), "先通过打开项目") {
			t.Fatalf("folder %q: %d %s", workspace, w.Code, w.Body.String())
		}
	}
	body, _ = json.Marshal(map[string]string{"desktop": "../other", "workspace": root})
	if w := desktopRequestForTest(s, "POST", route, body); w.Code != http.StatusBadRequest || !strings.Contains(w.Body.String(), "桌面实例") {
		t.Fatal("invalid instance", w.Code, w.Body.String())
	}
}

func TestDesktopFilePathsStayInProjectGrants(t *testing.T) {
	project, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	file := filepath.Join(project, "中文 Word #+%.docx")
	if err := os.WriteFile(file, []byte("document"), 0600); err != nil {
		t.Fatal(err)
	}
	for _, path := range []string{file, project} {
		got, err := resolveProjectFilePath(guestPath(path), []string{project})
		want, _ := filepath.EvalSymlinks(path)
		if err != nil || got != want {
			t.Fatalf("project file did not map: %q %v", got, err)
		}
	}
	outside := filepath.Join(t.TempDir(), "secret.txt")
	if err := os.WriteFile(outside, []byte("private"), 0600); err != nil {
		t.Fatal(err)
	}
	for _, path := range []string{outside, project + "-sibling/secret.txt", guestPath(project) + "/../secret", "file:///etc/passwd", "relative", guestPath(file) + "\x00", guestPath(project) + "/missing"} {
		if got, err := resolveProjectFilePath(path, []string{project}); err == nil {
			t.Fatalf("ungranted path accepted: %q -> %q", path, got)
		}
	}
	link := filepath.Join(project, "outside-link")
	if err := os.Symlink(filepath.Dir(outside), link); err != nil {
		t.Skip("symlink unavailable: " + err.Error())
	}
	if _, err := resolveProjectFilePath(guestPath(filepath.Join(link, "secret.txt")), []string{project}); err == nil {
		t.Fatal("host-side symlink escaped project")
	}
	if _, err := resolveProjectFilePath(guestPath(link), []string{link}); err == nil {
		t.Fatal("replaced root accepted as a directory grant")
	}
}

func TestDesktopFileOpenCommandsPreservePaths(t *testing.T) {
	path := "/tmp/项目/Word #+%; $(touch unsafe).docx"
	for _, tc := range []struct {
		platform  string
		directory bool
		want      []string
	}{
		{"darwin", false, []string{"/usr/bin/open", "--", path}},
		{"windows", false, []string{"rundll32.exe", "url.dll,FileProtocolHandler", path}},
		{"windows", true, []string{"explorer.exe", path}},
		{"linux", false, []string{"gio", "open", path}},
	} {
		got := hostOpenCommand(context.Background(), tc.platform, path, tc.directory).Args
		if !reflect.DeepEqual(got, tc.want) {
			t.Fatalf("%s: %#v", tc.platform, got)
		}
	}
}

func TestDesktopFileExecutableTypesDowngradeToReveal(t *testing.T) {
	for _, unsafeName := range []string{
		"payload.exe", "script.bat", "script.ps1", "shortcut.lnk",
		"run.command", "Evil.app", "launcher.desktop", "install.sh",
	} {
		darwinArgs := hostFileCommand("darwin", "/tmp/proj/"+unsafeName, "open", strings.HasSuffix(unsafeName, ".app")).Args
		if !reflect.DeepEqual(darwinArgs, []string{"/usr/bin/open", "-R", "--", "/tmp/proj/" + unsafeName}) {
			t.Fatalf("darwin open did not downgrade %s to reveal: %#v", unsafeName, darwinArgs)
		}
		winArgs := hostFileCommand("windows", `C:\proj\`+unsafeName, "open", false).Args
		if !reflect.DeepEqual(winArgs, []string{"explorer.exe", `/select,C:\proj\` + unsafeName}) {
			t.Fatalf("windows open did not downgrade %s to reveal: %#v", unsafeName, winArgs)
		}
	}
	dir := t.TempDir()
	shebangFile := filepath.Join(dir, "README.txt")
	if err := os.WriteFile(shebangFile, []byte("#!/bin/sh\nid\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if !hasExecutableFileHeader(shebangFile) {
		t.Fatal("expected shebang header to be detected as executable")
	}
	plainDoc := filepath.Join(dir, "notes.txt")
	if err := os.WriteFile(plainDoc, []byte("hello world\n"), 0o600); err != nil {
		t.Fatal(err)
	}
	if hasExecutableFileHeader(plainDoc) {
		t.Fatal("plain text falsely flagged as executable header")
	}
}

func TestDesktopFileOpenAdmissionRejectsUntrustedRequests(t *testing.T) {
	s := testServer(t)
	s.ready = true
	path := "/api/input/files/desktop/open"
	body := `{"id":"` + testBrowserFileID + `","stage":"claim"}`
	for _, tc := range []struct {
		origin string
		auth   bool
		body   string
		code   int
	}{
		{s.origin, false, body, 401},
		{"https://untrusted.example", true, body, 403},
		{s.origin, true, `{"id":"../host-path","stage":"claim"}`, 400},
		{s.origin, true, `{"id":"` + testBrowserFileID + `","stage":"open","path":"/etc/passwd"}`, 400},
	} {
		w := request(s, "POST", path, tc.origin, tc.body, tc.auth)
		if w.Code != tc.code {
			t.Fatal(w.Code, w.Body.String())
		}
	}
	s.account.lock()
	if w := request(s, "POST", path, s.origin, body, true); w.Code != 423 {
		t.Fatal("locked file operation accepted", w.Code)
	}
}

func TestDesktopFileErrorsReachNativeCaller(t *testing.T) {
	origin := ""
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Origin") != origin || r.Header.Get(connectionHeader) != "connection-one" {
			t.Error("missing file operation origin or connection binding")
		}
		http.Error(w, "只能打开 SuperCage 项目目录中的文件和文件夹", 400)
	}))
	defer server.Close()
	origin = server.URL
	client := &controllerClient{origin: server.URL, client: server.Client()}
	client.client.Transport = connectionTransport{base: http.DefaultTransport, id: "connection-one"}
	err := desktopOpenCall(client, map[string]string{"id": testBrowserFileID, "stage": "claim"}, nil)
	if err == nil || err.Error() != "只能打开 SuperCage 项目目录中的文件和文件夹" {
		t.Fatal("native caller lost useful error", err)
	}
}

func TestDesktopFileNativeReveal(t *testing.T) {
	if os.Getenv("CAGE_TEST_NATIVE_REVEAL") != "1" {
		t.Skip("explicit desktop integration test")
	}
	project := t.TempDir()
	file := filepath.Join(project, "SuperCage 生成的 Word 测试.docx")
	if fixture := os.Getenv("CAGE_TEST_NATIVE_REVEAL_PATH"); fixture != "" {
		file, project = fixture, filepath.Dir(fixture)
	} else {
		if err := os.WriteFile(file, []byte("reveal fixture"), 0600); err != nil {
			t.Fatal(err)
		}
	}
	resolved, err := resolveProjectFilePath(guestPath(file), []string{project})
	if err != nil {
		t.Fatal(err)
	}
	if err = openHostFile(resolved, "reveal"); err != nil {
		t.Fatal(err)
	}
	if os.Getenv("CAGE_TEST_NATIVE_OPEN") == "1" {
		if err = openHostFile(resolved, "open"); err != nil {
			t.Fatal(err)
		}
	}
}

func TestDesktopFileOpenResolvesDownloadsAndForcesReveal(t *testing.T) {
	s := testServer(t)
	s.ready = true

	if err := os.MkdirAll(filepath.Join(s.environmentDir(), "Downloads"), 0700); err != nil {
		t.Fatal(err)
	}
	envDir := s.environmentDir()
	downloadsDir := filepath.Join(envDir, "Downloads")
	staged := filepath.Join(downloadsDir, "汇报 PPT #1.pptx")
	if err := os.WriteFile(staged, []byte("pptx-staged"), 0600); err != nil {
		t.Fatal(err)
	}
	wantStaged, err := filepath.EvalSymlinks(staged)
	if err != nil {
		t.Fatal(err)
	}
	wantDownloadsDir, err := filepath.EvalSymlinks(downloadsDir)
	if err != nil {
		t.Fatal(err)
	}

	// Direct path inside environmentDir/Downloads (e.g. older guest without download_id)
	// resolves cleanly even though environmentDir is not in projectPaths(), and always forces reveal.
	resolved, matched, err := resolveDownloadDirFilePath(guestPath(staged), envDir)
	if err != nil || !matched || resolved != wantStaged {
		t.Fatalf("download dir file resolution failed: resolved=%q matched=%v err=%v", resolved, matched, err)
	}
	target, action, err := safeDownloadOpenTarget(resolved)
	if err != nil || target != wantStaged || action != "reveal" {
		t.Fatalf("download file must force reveal: target=%q action=%q err=%v", target, action, err)
	}

	// Opening the Downloads directory itself is allowed and opens the folder.
	resolved, matched, err = resolveDownloadDirFilePath(guestPath(downloadsDir), envDir)
	if err != nil || !matched || resolved != wantDownloadsDir {
		t.Fatalf("downloads dir resolution failed: resolved=%q matched=%v err=%v", resolved, matched, err)
	}
	target, action, err = safeDownloadOpenTarget(resolved)
	if err != nil || target != wantDownloadsDir || action != "open" {
		t.Fatalf("downloads dir must open folder: target=%q action=%q err=%v", target, action, err)
	}

	// Traversal and symlinks out of Downloads must be rejected.
	outside := filepath.Join(t.TempDir(), "secret.txt")
	if err := os.WriteFile(outside, []byte("secret"), 0600); err != nil {
		t.Fatal(err)
	}
	if _, matched, err := resolveDownloadDirFilePath(guestPath(downloadsDir)+"/../secret.txt", envDir); matched || err != nil {
		t.Fatalf("traversal unexpectedly matched Downloads: matched=%v err=%v", matched, err)
	}
	escapeLink := filepath.Join(downloadsDir, "escape.txt")
	if err := os.Symlink(outside, escapeLink); err == nil {
		if got, matched, err := resolveDownloadDirFilePath(guestPath(escapeLink), envDir); !matched || err == nil {
			t.Fatalf("symlink escaped Downloads: got=%q matched=%v err=%v", got, matched, err)
		}
	}

	// A fresh export has no local receipt until a downloads poll or Save As.
	target, action, err = s.resolveDesktopDownloadOpen(testBrowserFileID, guestPath(staged), false)
	if err != nil || action != "reveal" || target != wantStaged {
		t.Fatalf("unpolled download: %q %q %v", target, action, err)
	}

	// A SavedDownload receipt (e.g. saved via host Save As into user's Downloads folder,
	// outside both projects and environmentDir) resolves directly to the user's saved file.
	userDownloads, err := filepath.EvalSymlinks(t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	savedFile := filepath.Join(userDownloads, "季度汇报.pptx")
	if err := os.WriteFile(savedFile, []byte("pptx-saved"), 0600); err != nil {
		t.Fatal(err)
	}
	if err := rememberDownload(s.profile, SavedDownload{ID: testBrowserFileID, Name: "季度汇报.pptx", Path: savedFile}, false); err != nil {
		t.Fatal(err)
	}
	target, action, err = s.resolveDesktopDownloadOpen(testBrowserFileID, guestPath(staged), false)
	if err != nil || target != savedFile || action != "reveal" {
		t.Fatalf("saved download did not resolve to user Save As target: target=%q action=%q err=%v", target, action, err)
	}
	// Even directory reveal highlights the saved file while it exists.
	target, action, err = s.resolveDesktopDownloadOpen(testBrowserFileID, guestPath(downloadsDir), true)
	if err != nil || target != savedFile || action != "reveal" {
		t.Fatalf("directory reveal did not highlight saved download: target=%q action=%q err=%v", target, action, err)
	}

	// If the Save As copy is removed: directory=true opens its parent folder; directory=false falls back to staged copy.
	if err := os.Remove(savedFile); err != nil {
		t.Fatal(err)
	}
	target, action, err = s.resolveDesktopDownloadOpen(testBrowserFileID, guestPath(downloadsDir), true)
	if err != nil || target != userDownloads || action != "open" {
		t.Fatalf("missing saved file with directory=true did not open parent folder: target=%q action=%q err=%v", target, action, err)
	}
	target, action, err = s.resolveDesktopDownloadOpen(testBrowserFileID, guestPath(staged), false)
	if err != nil || target != wantStaged || action != "reveal" {
		t.Fatalf("missing saved file did not fall back to staged copy: target=%q action=%q err=%v", target, action, err)
	}

	// Invalid download ID is rejected.
	if _, _, err := s.resolveDesktopDownloadOpen("../bad", guestPath(staged), false); err == nil {
		t.Fatal("invalid download_id accepted")
	}
}
