"""Cross-platform unit tests for 3-platform phone-desktop target resolution and window verification."""
import importlib.util
from pathlib import Path
import sys
import types
import unittest
from unittest.mock import Mock, patch


def load_module(filename, module_name, env=None):
    fcntl = types.ModuleType('fcntl')
    fcntl.LOCK_EX = 2
    fcntl.flock = Mock()

    pwd = types.ModuleType('pwd')
    pwd.getpwnam = Mock(return_value=types.SimpleNamespace(pw_name='cage', pw_gid=1000, pw_uid=1000, pw_dir='/home/cage'))

    pil = types.ModuleType('PIL')
    pil.Image = types.SimpleNamespace(Resampling=types.SimpleNamespace(LANCZOS=1))

    xlib = types.ModuleType('Xlib')
    xlib.X = types.SimpleNamespace(
        AnyPropertyType=0, IsViewable=2, ZPixmap=2,
        KeyPress=2, KeyRelease=3, ButtonPress=4, ButtonRelease=5, MotionNotify=6,
    )
    xlib.XK = types.SimpleNamespace(string_to_keysym=lambda name: 1)
    xlib.Xutil = types.SimpleNamespace(PMinSize=1)
    xlib.display = types.SimpleNamespace(Display=Mock)
    xlib.error = types.SimpleNamespace(XError=Exception)

    xlib_ext = types.ModuleType('Xlib.ext')
    xlib_ext.composite = types.SimpleNamespace(RedirectAutomatic=0)
    xlib_ext.xtest = types.SimpleNamespace(fake_input=Mock())

    stubs = {
        'fcntl': fcntl,
        'pwd': pwd,
        'PIL': pil,
        'Xlib': xlib,
        'Xlib.ext': xlib_ext,
    }
    path = Path(__file__).resolve().with_name(filename)
    spec = importlib.util.spec_from_file_location(module_name, path)
    module = importlib.util.module_from_spec(spec)
    with patch.dict(sys.modules, stubs):
        with patch.dict('os.environ', env or {}, clear=False):
            spec.loader.exec_module(module)
    return module


class PhoneDesktopThreePlatformTests(unittest.TestCase):
    def test_resolve_desktop_target_supports_default_and_isolated_three_platforms(self):
        control = load_module('control.py', 'phone_desktop_control_3p')
        user = types.SimpleNamespace(pw_dir='/home/cage')
        fake_bin = Mock()
        fake_bin.is_file.return_value = True
        with patch.dict(control.PROVIDER_BINARIES, {
            'claude': fake_bin,
            'antigravity': fake_bin,
            'codex': fake_bin,
        }):
            default = control.resolve_desktop_target({}, user)
            self.assertEqual(default['desktop_id'], 'default')
            self.assertEqual(default['provider'], 'claude')
            self.assertEqual(default['service'], 'cage-claude-desktop.service')
            self.assertEqual(default['runtime_dir'], Path('/run/cage-desktop'))
            self.assertEqual(default['display'], ':78')

            iso_id = 'a1b2c3d4e5f60718293a4b5c'
            for provider in ('claude', 'antigravity', 'codex'):
                target = control.resolve_desktop_target({'desktop_id': iso_id, 'provider': provider}, user)
                self.assertEqual(target['desktop_id'], iso_id)
                self.assertEqual(target['provider'], provider)
                self.assertEqual(target['service'], f'desktop-{iso_id}.service')
                self.assertEqual(target['runtime_dir'], Path(f'/run/desktop-{iso_id}'))
                self.assertEqual(target['desktop_home'], f'/home/cage/.local/share/desktop-profiles/{iso_id}/home')

            for bad in (
                {'desktop_id': 'default', 'provider': 'antigravity'},
                {'desktop_id': 'default', 'provider': 'codex'},
                {'desktop_id': '../escape', 'provider': 'claude'},
                {'desktop_id': iso_id, 'provider': 'unknown'},
            ):
                with self.assertRaises(control.Failure) as ctx:
                    control.resolve_desktop_target(bad, user)
                self.assertEqual(ctx.exception.status, 400)

        missing_bin = Mock()
        missing_bin.is_file.return_value = False
        with patch.dict(control.PROVIDER_BINARIES, {'codex': missing_bin}):
            with self.assertRaises(control.Failure) as ctx:
                control.resolve_desktop_target({'desktop_id': 'a1b2c3d4e5f60718293a4b5c', 'provider': 'codex'}, user)
            self.assertEqual(ctx.exception.status, 501)

    def test_view_role_strictly_matches_active_provider_window_and_binary(self):
        cases = [
            ('claude', ('Claude', 'com.anthropic.Claude'), '/usr/lib/claude-desktop/claude-desktop', True),
            ('claude', ('Antigravity', 'com.google.Antigravity'), '/usr/share/antigravity/antigravity', False),
            ('antigravity', ('Antigravity', 'com.google.Antigravity'), '/usr/share/antigravity/antigravity', True),
            ('antigravity', ('Claude', 'com.anthropic.Claude'), '/usr/lib/claude-desktop/claude-desktop', False),
            ('codex', ('ChatGPT', 'com.openai.ChatGPT'), '/usr/lib/chatgpt/chatgpt', True),
            ('codex', ('Antigravity', 'com.google.Antigravity'), '/usr/share/antigravity/antigravity', False),
        ]
        for provider, wm_class, exe_path, expected in cases:
            view_mod = load_module('view.py', f'phone_desktop_view_3p_{provider}', env={
                'CAGE_DESKTOP_PROVIDER': provider,
                'CAGE_DESKTOP_RUNTIME': '/run/desktop-0123456789abcdef01234567',
                'CAGE_DESKTOP_HOME': '/home/cage/.local/share/desktop-profiles/0123456789abcdef01234567/home',
            })
            view = view_mod.View.__new__(view_mod.View)
            view.values = lambda _win, _name: [1234]
            win = Mock()
            win.get_attributes.return_value = types.SimpleNamespace(map_state=view_mod.X.IsViewable)
            win.get_wm_class.return_value = wm_class
            with patch.object(view_mod.os, 'getuid', create=True, return_value=1000), \
                 patch.object(view_mod.Path, 'stat', return_value=types.SimpleNamespace(st_uid=1000)), \
                 patch.object(view_mod.os, 'readlink', return_value=exe_path), \
                 patch.object(view_mod.os.path, 'realpath', side_effect=lambda p: p):
                got = view.role(win)
                self.assertEqual(got, 'desktop' if expected else '', f'provider={provider} class={wm_class} exe={exe_path}')


if __name__ == '__main__':
    unittest.main()
