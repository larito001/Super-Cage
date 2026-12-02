import http.client
import importlib.util
import io
import json
import os
from pathlib import Path
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import types
import unittest
from unittest.mock import patch

spec = importlib.util.spec_from_file_location('desktop_files', Path(__file__).with_name('desktop-files.py'))
files = importlib.util.module_from_spec(spec)
spec.loader.exec_module(files)


class FileBrokerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.delivered = []
        self.broker = files.Broker(self.temp.name, lambda request, paths: self.delivered.append((request, paths)))

    def test_original_bytes_names_and_lazy_reads(self):
        key = self.broker.start('chooser', multiple=True)['id']
        for name, data in [('视频 #+%.mp4', bytes(range(256)) * 32768), ('空文档.txt', b'')]:
            self.broker.receive(key, name, iter(lambda: stream.read(65536), b'') if (stream := io.BytesIO(data)) else [])
        self.assertEqual(self.broker.snapshot()['uploads'][0]['target'], 'desktop')
        self.broker.finish(key)
        paths = self.delivered[0][1]
        self.assertEqual(Path(paths[0]).name, '视频 #+%.mp4')
        self.assertEqual(Path(paths[0]).read_bytes(), bytes(range(256)) * 32768)
        self.assertEqual(Path(paths[1]).read_bytes(), b'')
        self.assertEqual(self.broker.snapshot()['uploads'], [])

    def test_single_selection_invalid_names_and_cancel_midstream(self):
        key = self.broker.start('chooser', multiple=False)['id']
        for name in ['../secret', 'a/b', 'a\\b', '..', 'a\x00b']:
            with self.assertRaises(ValueError): self.broker.receive(key, name, [b'bad'])
        self.broker.receive(key, 'one.txt', [b'one'])
        with self.assertRaises(ValueError): self.broker.receive(key, 'two.txt', [b'two'])
        self.broker.cancel(key)
        self.assertIsNone(self.delivered[-1][1])
        key = self.broker.start('paste')['id']
        def chunks():
            yield b'partial'
            self.broker.cancel(key)
            yield b'rejected'
        with self.assertRaises(ValueError): self.broker.receive(key, 'video.mp4', chunks())
        self.assertFalse((Path(self.temp.name) / key).exists())
        with self.assertRaises(ValueError): self.broker.finish(key)

    def test_failed_delivery_cleans_batch(self):
        key = self.broker.start('drop')['id']
        self.broker.receive(key, 'video.mp4', [b'content'])
        def fail(*_): raise ValueError('target closed')
        self.broker.deliver = fail
        with self.assertRaisesRegex(ValueError, 'target closed'): self.broker.finish(key)
        self.assertFalse((Path(self.temp.name) / key).exists())

    def test_image_preparation_retains_focus_and_releases_received_bytes(self):
        context = 'a' * 32
        received = []
        def paste(paths, expected_context=None):
            received.append((Path(paths[0]).read_bytes(), expected_context))
        with patch.object(files, 'image_context', lambda: context), patch.object(files, 'paste_files', paste):
            key = self.broker.start('image')['id']
            self.broker.receive(key, 'image.png', [b'PNG fixture'])
            with self.assertRaises(ValueError):
                self.broker.finish(key)
            self.broker.finish_image(key)
            self.assertEqual(received, [(b'PNG fixture', 'a' * 32)])
            self.assertFalse((Path(self.temp.name) / key).exists())
            key = self.broker.start('image')['id']
            self.broker.receive(key, 'image.png', [b'old image'])
            context = 'b' * 32
            with self.assertRaisesRegex(ValueError, '接收位置已变化'):
                self.broker.finish_image(key)
            self.assertEqual(len(received), 1)
            self.assertFalse((Path(self.temp.name) / key).exists())

    def test_directory_selection_returns_live_directory_without_copying(self):
        project = Path(self.temp.name) / '项目 #+%'
        project.mkdir()
        (project / 'keep.txt').write_text('project data')
        key = self.broker.start('chooser', multiple=False, directory=True)['id']
        self.assertTrue(self.broker.snapshot()['uploads'][0]['directory'])
        with self.assertRaises(ValueError): self.broker.receive(key, 'file.txt', [b'wrong mode'])
        with self.assertRaises(ValueError): self.broker.choose_directory(key, str(project / 'missing'))
        with self.assertRaises(ValueError): self.broker.choose_directory(key, 'relative')
        self.broker.choose_directory(key, str(project))
        self.assertEqual(self.delivered[-1][1], [str(project)])
        self.assertEqual(self.broker.snapshot()['uploads'], [])
        self.assertEqual((project / 'keep.txt').read_text(), 'project data')
        key = self.broker.start('chooser', multiple=False, directory=True)['id']
        self.broker.cancel(key)
        self.assertIsNone(self.delivered[-1][1])
        self.assertTrue(project.is_dir())
        key = self.broker.start('chooser')['id']
        with self.assertRaises(ValueError): self.broker.choose_directory(key, str(project))

    def test_local_file_uri_and_relative_folder_become_single_use_requests(self):
        document = Path(self.temp.name) / '报告 #+%.docx'
        document.write_bytes(b'document')
        key = self.broker.open_path(document.as_uri(), 'reveal')['id']
        self.assertEqual(self.broker.snapshot()['opens'], [{'id': key}])
        # Two native windows must not launch the same action twice.
        results = []
        threads = [threading.Thread(target=lambda: results.append(self.broker.claim_open(key))) for _ in range(2)]
        for thread in threads: thread.start()
        for thread in threads: thread.join()
        self.assertEqual(sum(r.get('handled', False) for r in results), 1)
        self.assertIn({'id': key, 'path': str(document.resolve()), 'action': 'reveal'}, results)
        self.broker.complete_open(key)
        self.assertEqual(self.broker.snapshot()['opens'], [])
        self.assertEqual(self.broker.claim_open(key), {'handled': True})
        for path in ['', 'file://remote-host/etc/passwd', document.as_uri() + '?invalid', 'https://example.com']:
            with self.assertRaises((ValueError, OSError)):
                self.broker.open_path(path)

    def test_claim_open_forwards_download_metadata(self):
        document = Path(self.temp.name) / '汇报.pptx'
        document.write_bytes(b'ppt')
        class StubDownloads:
            def resolve_open(self, path):
                return {'path': '/shared/Downloads/汇报.pptx', 'download_id': '11111111-1111-1111-1111-111111111111', 'directory': True}
        broker = files.Broker(Path(self.temp.name) / 'with-dl', downloads=StubDownloads())
        key = broker.open_path(str(document), 'reveal')['id']
        claimed = broker.claim_open(key)
        self.assertEqual(claimed, {
            'id': key,
            'path': '/shared/Downloads/汇报.pptx',
            'action': 'reveal',
            'download_id': '11111111-1111-1111-1111-111111111111',
            'directory': True,
        })

    def test_portal_failure_timeout_and_close_release_requests(self):
        chooser = self.broker.start('chooser')['id']
        self.broker.complete_open(chooser)
        self.assertIn(chooser, self.broker.requests)
        self.broker.cancel(chooser)
        key = self.broker.open_path(self.temp.name, 'reveal', handle='/request/test')['id']
        self.broker.claim_open(key)
        self.broker.complete_open(key, 'permission denied')
        self.assertIsNone(self.delivered[-1][1])
        key = self.broker.open_path(self.temp.name, handle='/request/timeout')['id']
        self.broker.requests[key]['created'] -= 61
        self.assertEqual(self.broker.snapshot()['opens'], [])
        self.assertNotIn(key, self.broker.requests)
        self.assertIsNone(self.delivered[-1][1])

    def test_drop_coordinates_validation_and_portal_routing(self):
        key = self.broker.start('drop', x=0.25, y=0.75)['id']
        request = self.broker.get(key)
        self.assertEqual((request['x'], request['y']), (0.25, 0.75))
        for bad in (
            {'x': -0.1, 'y': 0.5},
            {'x': 0.5, 'y': 1.1},
            {'x': float('nan'), 'y': 0.5},
            {'x': True, 'y': 0.5},
            {'x': 0.5},
        ):
            with self.assertRaises(ValueError):
                self.broker.start('drop', **bad)

        portal = object.__new__(files.Portal)
        dropped, pasted = [], []
        with patch.object(files, 'drop_files', lambda paths, x=None, y=None: dropped.append((paths, x, y))), \
             patch.object(files, 'paste_files', lambda paths, expected_context=None: pasted.append(paths)):
            portal.deliver({'kind': 'drop', 'x': 0.4, 'y': 0.6}, ['/tmp/pic.png'])
            portal.deliver({'kind': 'paste'}, ['/tmp/doc.pdf'])
        self.assertEqual(dropped, [(['/tmp/pic.png'], 0.4, 0.6)])
        self.assertEqual(pasted, [['/tmp/doc.pdf']])

    def test_image_png_bytes_reads_png_and_skips_non_images(self):
        png_path = Path(self.temp.name) / 'sample.png'
        png_header = b'\x89PNG\r\n\x1a\nfixture'
        png_path.write_bytes(png_header)
        txt_path = Path(self.temp.name) / 'note.txt'
        txt_path.write_text('hello', encoding='utf-8')
        self.assertEqual(files.image_png_bytes(str(png_path)), png_header)
        self.assertIsNone(files.image_png_bytes(str(txt_path)))

    def test_xdnd_drop_chromium_gtk_and_rejection_handshakes(self):
        image = Path(self.temp.name) / 'photo #1.png'
        image.write_bytes(b'\x89PNG\r\n\x1a\nimg')
        expected_uri = (image.as_uri() + '\r\n').encode('utf-8')

        def run_xdnd_scenario(mode):
            atoms = {}
            def intern_atom(name):
                if name not in atoms:
                    atoms[name] = 100 + len(atoms)
                return atoms[name]

            X = types.SimpleNamespace(
                NONE=0,
                CurrentTime=0,
                AnyPropertyType=0,
                CopyFromParent=0,
                InputOnly=2,
                InputOutput=1,
                IsViewable=2,
                PropertyChangeMask=1,
                NoEventMask=0,
                PropertyNotify=28,
                SelectionRequest=30,
                ClientMessage=33,
            )
            Xatom = types.SimpleNamespace(ATOM=4, STRING=31, WINDOW=33)
            class FakeXError(Exception):
                pass
            error = types.SimpleNamespace(XError=FakeXError)

            class FakeClientMessage:
                def __init__(self, window, client_type, data):
                    self.type = X.ClientMessage
                    self.window = window
                    self.client_type = client_type
                    self.data = data

            class FakeSelectionNotify:
                def __init__(self, time, requestor, selection, target, property):
                    self.time = time
                    self.requestor = requestor
                    self.selection = selection
                    self.target = target
                    self.property = property

            protocol = types.SimpleNamespace(
                event=types.SimpleNamespace(
                    ClientMessage=FakeClientMessage,
                    SelectionNotify=FakeSelectionNotify,
                )
            )

            events = []
            sent_messages = []
            written_props = []
            selection_notifies = []
            warped = []

            class FakeWindow:
                def __init__(self, wid, geom, props=None, children=None, win_class=1):
                    self.id = wid
                    self._geom = geom
                    self._props = dict(props or {})
                    self._children = list(children or [])
                    self._win_class = win_class
                    self.destroyed = False

                def query_tree(self):
                    return types.SimpleNamespace(children=list(self._children))

                def get_attributes(self):
                    return types.SimpleNamespace(map_state=X.IsViewable, win_class=self._win_class)

                def get_geometry(self):
                    return self._geom

                def get_full_property(self, atom, _prop_type):
                    val = self._props.get(atom)
                    if val is None:
                        return None
                    return types.SimpleNamespace(format=32, value=val)

                def create_window(self, *_args):
                    src = FakeWindow(999, types.SimpleNamespace(x=0, y=0, width=1, height=1, border_width=0), win_class=X.InputOnly)
                    windows[src.id] = src
                    return src

                def change_attributes(self, **_kwargs):
                    pass

                def change_property(self, prop, prop_type, fmt, data):
                    written_props.append((self.id, prop, prop_type, fmt, data))
                    if prop == atoms.get('CAGE_XDND_TIME'):
                        events.append(types.SimpleNamespace(type=X.PropertyNotify, window=self, atom=prop, time=12345))

                def set_selection_owner(self, sel, _ts):
                    owners[sel] = self

                def warp_pointer(self, x, y):
                    warped.append((x, y))

                def send_event(self, ev, **_kwargs):
                    if isinstance(ev, FakeSelectionNotify):
                        selection_notifies.append(ev)
                        return
                    sent_messages.append((self.id, ev.window.id, ev.client_type, ev.data[1]))
                    if ev.client_type == atoms['XdndPosition']:
                        pos_count[0] += 1
                        if mode == 'chromium':
                            if pos_count[0] == 1:
                                events.append(types.SimpleNamespace(
                                    type=X.SelectionRequest,
                                    requestor=proxy_win,
                                    selection=atoms['XdndSelection'],
                                    target=atoms['text/uri-list'],
                                    property=777,
                                    time=12345,
                                ))
                                events.append(FakeClientMessage(src_ref[0], atoms['XdndStatus'], (32, [target_win.id, 0, 0, 0, 0])))
                            else:
                                events.append(FakeClientMessage(src_ref[0], atoms['XdndStatus'], (32, [target_win.id, 1, 0, 0, atoms['XdndActionCopy']])))
                        elif mode == 'gtk':
                            events.append(FakeClientMessage(src_ref[0], atoms['XdndStatus'], (32, [target_win.id, 1, 0, 0, atoms['XdndActionCopy']])))
                        elif mode == 'reject':
                            events.append(FakeClientMessage(src_ref[0], atoms['XdndStatus'], (32, [target_win.id, 0, 0, 0, 0])))
                    elif ev.client_type == atoms['XdndDrop']:
                        if mode == 'gtk':
                            events.append(types.SimpleNamespace(
                                type=X.SelectionRequest,
                                requestor=proxy_win,
                                selection=atoms['XdndSelection'],
                                target=atoms['TARGETS'],
                                property=776,
                                time=12345,
                            ))
                            events.append(types.SimpleNamespace(
                                type=X.SelectionRequest,
                                requestor=proxy_win,
                                selection=atoms['XdndSelection'],
                                target=atoms['text/uri-list'],
                                property=777,
                                time=12345,
                            ))
                        events.append(FakeClientMessage(src_ref[0], atoms['XdndFinished'], (32, [target_win.id, 1, atoms['XdndActionCopy'], 0, 0])))

                def destroy(self):
                    self.destroyed = True

            # Pre-intern core atoms so properties on windows match.
            xdnd_aware = intern_atom('XdndAware')
            xdnd_proxy = intern_atom('XdndProxy')
            owners = {}
            pos_count = [0]
            proxy_win = FakeWindow(300, types.SimpleNamespace(x=0, y=0, width=1600, height=1000, border_width=0),
                                   props={xdnd_proxy: [300], xdnd_aware: [5]})
            target_win = FakeWindow(200, types.SimpleNamespace(x=0, y=0, width=1600, height=1000, border_width=0),
                                    props={xdnd_proxy: [300]} if mode == 'chromium' else {xdnd_aware: [5]})
            frame_win = FakeWindow(150, types.SimpleNamespace(x=0, y=0, width=1600, height=1000, border_width=0),
                                   children=[target_win])
            root_win = FakeWindow(1, types.SimpleNamespace(x=0, y=0, width=1600, height=1000, border_width=0),
                                  children=[frame_win])
            windows = {1: root_win, 150: frame_win, 200: target_win, 300: proxy_win}
            src_ref = [None]

            class FakeDisplay:
                def intern_atom(self, name):
                    return intern_atom(name)

                def screen(self):
                    return types.SimpleNamespace(root=root_win)

                def create_resource_object(self, _kind, wid):
                    return windows[wid]

                def get_selection_owner(self, sel):
                    src_ref[0] = owners.get(sel, X.NONE)
                    return src_ref[0]

                def flush(self):
                    pass

                def sync(self):
                    pass

                def pending_events(self):
                    return len(events)

                def next_event(self):
                    return events.pop(0)

                def fileno(self):
                    return 0

                def close(self):
                    pass

            fake_display = types.SimpleNamespace(Display=FakeDisplay)
            fake_xlib = types.ModuleType('Xlib')
            fake_xlib.X = X
            fake_xlib.Xatom = Xatom
            fake_xlib.display = fake_display
            fake_xlib.error = error
            fake_xlib.protocol = protocol

            def fake_select(_r, _w, _x, _timeout):
                return ([], [], [])

            with patch.dict(sys.modules, {'Xlib': fake_xlib}), \
                 patch.object(files.select, 'select', fake_select):
                ok = files.xdnd_drop([str(image)], x=0.25, y=0.75, status_timeout=0.05, finish_timeout=0.05, retry_interval=0.005)
            return ok, atoms, sent_messages, written_props, selection_notifies, warped

        # 1. Chromium async flow with XdndProxy and initial accept=0 -> retry accept=1
        ok, atoms, msgs, props, notifies, warped = run_xdnd_scenario('chromium')
        self.assertTrue(ok)
        self.assertEqual(warped, [(400, 749)])
        # Messages go to proxy_win (300) with window=target_win (200)
        self.assertEqual(msgs[0][:3], (300, 200, atoms['XdndEnter']))
        self.assertEqual(msgs[1][:3], (300, 200, atoms['XdndPosition']))
        self.assertEqual(msgs[1][3][2], (400 << 16) | 749)
        self.assertTrue(any(m[2] == atoms['XdndDrop'] for m in msgs))
        self.assertTrue(any(p[4] == expected_uri for p in props))
        self.assertTrue(any(n.property == 777 for n in notifies))

        # 2. GTK flow requesting TARGETS and text/uri-list after XdndDrop
        ok, atoms, msgs, props, notifies, _ = run_xdnd_scenario('gtk')
        self.assertTrue(ok)
        self.assertTrue(any(p[4] == [atoms['TARGETS'], atoms['text/uri-list']] for p in props))
        self.assertTrue(any(p[4] == expected_uri for p in props))

        # 3. Rejected drop sends XdndLeave and returns False
        ok, atoms, msgs, _props, _notifies, _ = run_xdnd_scenario('reject')
        self.assertFalse(ok)
        self.assertTrue(any(m[2] == atoms['XdndLeave'] for m in msgs))
        self.assertFalse(any(m[2] == atoms['XdndDrop'] for m in msgs))

    def test_drop_files_falls_back_to_paste_only_when_xdnd_rejected(self):
        class FakeProcess:
            def __init__(self, reply):
                self.stdin = io.BytesIO()
                self.stdout = io.BytesIO(reply)
                self.terminated = False

            def wait(self, timeout=None):
                return 0

            def terminate(self):
                self.terminated = True

            def kill(self):
                self.terminated = True

        pasted = []
        with patch.object(files.subprocess, 'Popen', lambda *_a, **_kw: FakeProcess(b'ok\n')), \
             patch.object(files.select, 'select', lambda r, _w, _x, _t: (r, [], [])), \
             patch.object(files, 'paste_files', lambda paths: pasted.append(paths)):
            files.drop_files(['/tmp/a.png'], 0.5, 0.5)
        self.assertEqual(pasted, [])

        with patch.object(files.subprocess, 'Popen', lambda *_a, **_kw: FakeProcess(b'rejected\n')), \
             patch.object(files.select, 'select', lambda r, _w, _x, _t: (r, [], [])), \
             patch.object(files, 'paste_files', lambda paths: pasted.append(paths)):
            files.drop_files(['/tmp/a.png'], 0.5, 0.5)
        self.assertEqual(pasted, [['/tmp/a.png']])


@unittest.skipUnless(sys.platform == 'linux' and os.environ.get('DBUS_SESSION_BUS_ADDRESS'),
                     'requires an isolated Linux D-Bus session')
class DesktopFileDBusTests(unittest.TestCase):
    def test_real_filemanager_portal_fd_and_xdg_open(self):
        import gi
        gi.require_version('Gio', '2.0')
        from gi.repository import Gio, GLib
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            document = root / 'Word 报告 #+%.docx'
            document.write_bytes(b'generated document')
            theme_file = root / 'theme-variant'
            theme_file.write_text('dark\n', encoding='utf-8')
            old_theme_env = os.environ.get('CAGE_THEME_VARIANT_FILE')
            os.environ['CAGE_THEME_VARIANT_FILE'] = str(theme_file)
            self.addCleanup(lambda: os.environ.__setitem__('CAGE_THEME_VARIANT_FILE', old_theme_env) if old_theme_env is not None else os.environ.pop('CAGE_THEME_VARIANT_FILE', None))
            broker = files.Broker(root / 'uploads')
            portal = files.Portal(broker)
            broker.deliver = portal.deliver
            threading.Thread(target=portal.run, daemon=True).start()
            client = Gio.DBusConnection.new_for_address_sync(os.environ['DBUS_SESSION_BUS_ADDRESS'],
                Gio.DBusConnectionFlags.AUTHENTICATION_CLIENT | Gio.DBusConnectionFlags.MESSAGE_BUS_CONNECTION, None, None)

            version = client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                'org.freedesktop.DBus.Properties', 'Get', GLib.Variant('(ss)', ('org.freedesktop.portal.Settings', 'version')),
                GLib.VariantType.new('(v)'), Gio.DBusCallFlags.NONE, 5000, None)
            self.assertEqual(version.unpack(), (2,))

            read_outer = client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                'org.freedesktop.portal.Settings', 'Read', GLib.Variant('(ss)', ('org.freedesktop.appearance', 'color-scheme')),
                GLib.VariantType.new('(v)'), Gio.DBusCallFlags.NONE, 5000, None)
            self.assertEqual(read_outer.get_child_value(0).get_variant().get_variant().get_uint32(), 1)

            read_one = client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                'org.freedesktop.portal.Settings', 'ReadOne', GLib.Variant('(ss)', ('org.freedesktop.appearance', 'color-scheme')),
                GLib.VariantType.new('(v)'), Gio.DBusCallFlags.NONE, 5000, None)
            self.assertEqual(read_one.unpack(), (1,))

            read_all = client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                'org.freedesktop.portal.Settings', 'ReadAll', GLib.Variant('(as)', (['org.freedesktop.*'],)),
                GLib.VariantType.new('(a{sa{sv}})'), Gio.DBusCallFlags.NONE, 5000, None)
            self.assertEqual(read_all.unpack(), ({'org.freedesktop.appearance': {'color-scheme': 1}},))

            with self.assertRaises(GLib.Error) as missing_err:
                client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                    'org.freedesktop.portal.Settings', 'Read', GLib.Variant('(ss)', ('org.freedesktop.appearance', 'unknown')),
                    GLib.VariantType.new('(v)'), Gio.DBusCallFlags.NONE, 5000, None)
            self.assertIn('org.freedesktop.portal.Error.NotFound', str(missing_err.exception))

            responses, received = [], threading.Event()
            theme_changes, theme_changed = [], threading.Event()
            def response(_connection, _sender, _path, _interface, _signal, parameters):
                responses.append(parameters.unpack())
                received.set()
            def on_setting_changed(_connection, _sender, _path, _interface, _signal, parameters):
                theme_changes.append(parameters.unpack())
                theme_changed.set()
            client.signal_subscribe(None, 'org.freedesktop.portal.Request', 'Response', None, None,
                                    Gio.DBusSignalFlags.NONE, response)
            client.signal_subscribe(None, 'org.freedesktop.portal.Settings', 'SettingChanged', None, None,
                                    Gio.DBusSignalFlags.NONE, on_setting_changed)
            client.call_sync('org.freedesktop.FileManager1', '/org/freedesktop/FileManager1',
                'org.freedesktop.FileManager1', 'ShowItems', GLib.Variant('(ass)', ([document.as_uri()], '')),
                None, Gio.DBusCallFlags.NONE, 5000, None)
            key = broker.snapshot()['opens'][0]['id']
            self.assertEqual(broker.claim_open(key)['path'], str(document))
            broker.complete_open(key)

            for failure in (False, True):
                descriptors = Gio.UnixFDList.new()
                with document.open('rb') as source:
                    index = descriptors.append(source.fileno())
                result, _ = client.call_with_unix_fd_list_sync('org.freedesktop.portal.Desktop', files.ROOT,
                    'org.freedesktop.portal.OpenURI', 'OpenDirectory',
                    GLib.Variant('(sha{sv})', ('', index, {'handle_token': GLib.Variant('s', 'reveal_' + str(failure))})),
                    GLib.VariantType.new('(o)'), Gio.DBusCallFlags.NONE, 5000, descriptors, None)
                key = broker.snapshot()['opens'][0]['id']
                request = broker.claim_open(key)
                self.assertEqual(request['path'], str(document))
                self.assertEqual(request['action'], 'reveal')
                self.assertEqual(broker.requests[key]['handle'], result.unpack()[0])
                received.clear()
                broker.complete_open(key, 'test denied' if failure else '')
                self.assertTrue(received.wait(5))
                self.assertEqual(responses[-1], (2 if failure else 0, {}))

            # Run the actual shell and Python entry points against their private
            # Unix socket. This also exercises Electron's relative `.` fallback.
            sock = root / 'files.sock'
            server = files.FileServer(str(sock), files.Handler)
            server.broker = broker
            server.portal = portal
            threading.Thread(target=server.serve_forever, daemon=True).start()
            old_runtime = os.environ.get('XDG_RUNTIME_DIR')
            os.environ['XDG_RUNTIME_DIR'] = str(root)
            try:
                for argument, want in ((document.as_uri(), str(document)), ('.', str(root))):
                    subprocess.run(['sh', str(Path(__file__).with_name('guest-open.sh').resolve()), argument],
                                   cwd=root, check=True, timeout=10)
                    key = broker.snapshot()['opens'][0]['id']
                    self.assertEqual(broker.claim_open(key)['path'], want)
                    broker.complete_open(key)
                class UnixConn(http.client.HTTPConnection):
                    def connect(self):
                        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                        self.sock.settimeout(5)
                        self.sock.connect(str(sock))
                conn = UnixConn('localhost')
                conn.request('POST', '/appearance', json.dumps({'variant': 'light'}).encode(), {'Content-Type': 'application/json'})
                self.assertEqual(conn.getresponse().status, 200)
                conn.close()
                self.assertTrue(theme_changed.wait(5))
                self.assertEqual(theme_changes[-1], ('org.freedesktop.appearance', 'color-scheme', 2))
                read_after = client.call_sync('org.freedesktop.portal.Desktop', files.ROOT,
                    'org.freedesktop.portal.Settings', 'ReadOne', GLib.Variant('(ss)', ('org.freedesktop.appearance', 'color-scheme')),
                    GLib.VariantType.new('(v)'), Gio.DBusCallFlags.NONE, 5000, None)
                self.assertEqual(read_after.unpack(), (2,))
            finally:
                if old_runtime is None:
                    os.environ.pop('XDG_RUNTIME_DIR', None)
                else:
                    os.environ['XDG_RUNTIME_DIR'] = old_runtime
                server.shutdown()
                server.server_close()
                sock.unlink(missing_ok=True)

    def test_portal_version_four_and_open_socket_resolution(self):
        import socket as sockmod
        root = Path(tempfile.mkdtemp(prefix='cage-portal-v4-'))
        self.addCleanup(shutil.rmtree, root, True)
        # Verify portal advertises FileChooser version 4 for Electron defaultPath support.
        portal_source = Path(__file__).with_name('desktop-files.py').read_text()
        self.assertIn('self.new_uint(4)', portal_source)
        self.assertIn("self.option(options, 'current_name', '') or 'download'", portal_source)
        # Verify open_socket_path prefers $XDG_RUNTIME_DIR/files.sock when present.
        sock_path = root / 'files.sock'
        srv = sockmod.socket(sockmod.AF_UNIX, sockmod.SOCK_STREAM)
        srv.bind(str(sock_path))
        srv.listen(1)
        old_runtime = os.environ.get('XDG_RUNTIME_DIR')
        try:
            os.environ['XDG_RUNTIME_DIR'] = str(root)
            self.assertEqual(files.open_socket_path(), str(sock_path))
            os.environ['XDG_RUNTIME_DIR'] = str(root / 'empty')
            self.assertEqual(files.open_socket_path(), '/run/cage-desktop/files.sock')
        finally:
            srv.close()
            if old_runtime is None:
                os.environ.pop('XDG_RUNTIME_DIR', None)
            else:
                os.environ['XDG_RUNTIME_DIR'] = old_runtime


if __name__ == '__main__':
    unittest.main()
