import os
import unittest
from unittest.mock import patch
from disposable_target import validate_manifest, verified_target


class TargetSafety(unittest.TestCase):
    def test_missing_manifest_never_calls_docker(self):
        with patch.dict(os.environ, {}, clear=True), patch('disposable_target.command') as run:
            with self.assertRaises(ValueError):
                verified_target()
            run.assert_not_called()

    def test_unsafe_manifests(self):
        good = dict(project='m20b-fixture', container='supabase_db_m20b-fixture',
                    host='127.0.0.1', port=55322, database='postgres', api_port=55321,
                    api='http://127.0.0.1:55321', marker='a'*64,
                    container_id='synthetic-id', volume='synthetic-volume')
        self.assertEqual(validate_manifest(good), good)
        for key, value in [('project','game-ai-la-ke-gia-mao'), ('container','supabase_db_game-ai-la-ke-gia-mao'),
                           ('host','remote.example'), ('port',54322), ('api_port',54321),
                           ('marker',''), ('container_id',''), ('volume','')]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                validate_manifest({**good, key:value})

    def test_wrong_container_identity_rejected(self):
        import tempfile, json
        good = dict(project='m20b-fixture', container='supabase_db_m20b-fixture',
                    host='127.0.0.1', port=55322, database='postgres', api_port=55321,
                    api='http://127.0.0.1:55321', marker='a'*64,
                    container_id='expected-id', volume='synthetic-volume')
        with tempfile.NamedTemporaryFile(mode='w') as f:
            json.dump(good,f);f.flush()
            with patch.dict(os.environ,{'M20_TEST_MANIFEST':f.name}), patch('disposable_target.command',return_value='[{"Id":"different"}]') as run:
                with self.assertRaises(ValueError):verified_target()
                self.assertEqual(run.call_count,1)


if __name__ == '__main__':
    unittest.main()
