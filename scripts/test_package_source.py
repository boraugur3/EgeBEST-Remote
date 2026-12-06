import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location('source_package', Path(__file__).with_name('package-source.py'))
gate = importlib.util.module_from_spec(spec)
spec.loader.exec_module(gate)


class PublicationGateTests(unittest.TestCase):
    def test_sensitive_files_block_even_if_tracked(self):
        for name in ['.env.production', 'keys/signing.pfx', 'data/control.sqlite', '../outside.rs']:
            self.assertTrue(gate.inspect_entry(name, b'no secret text needed'))

    def test_credential_inside_normal_source_is_redacted(self):
        value = (b'A1b2' * 9)
        result = gate.inspect_entry('src/config.rs', b'api_key = "' + value + b'"')
        self.assertTrue(result)
        self.assertNotIn(value.decode(), repr(result))

    def test_only_exact_test_fixture_is_allowed(self):
        data = (gate.ROOT / gate.TEST_KEY).read_bytes()
        self.assertEqual(gate.inspect_entry(gate.TEST_KEY, data), [])
        self.assertTrue(gate.inspect_entry('other/test.pem', data))
        self.assertTrue(gate.inspect_entry(gate.TEST_KEY, data + b'changed'))


if __name__ == '__main__':
    unittest.main()
