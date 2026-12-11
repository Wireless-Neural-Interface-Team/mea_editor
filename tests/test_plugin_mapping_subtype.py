"""JSON mapping file is shared by several Mapping subtypes."""

from __future__ import annotations

import tempfile
import unittest
from pathlib import Path

from neurorehab_plugin.context import PluginRecord

from mea_editor import main as plugin_main


_SCHEMA = {
    "variants": [
        {"id": 1, "label": "Epicortical"},
        {"id": 2, "label": "In vitro"},
        {"id": 3, "label": "Intracerebral"},
        {"id": 4, "label": "MEA 112"},
        {"id": 5, "label": "MEA 128"},
        {"id": 6, "label": "Gone", "deleted_at": "2020-01-01"},
    ]
}


class _Api:
    def __init__(self, row: dict | None) -> None:
        self.row = row
        self.schema_entity: int | None = None
        self.field_variant: str | None = None
        self.listed_key: str | None = None

    def load_schema(self, entity_id: int) -> dict:
        self.schema_entity = entity_id
        return _SCHEMA

    def get_record(self, record_id: int, *, entity_id: int) -> dict | None:
        del record_id, entity_id
        return self.row

    def field_key_for_label(self, label: str, *, entity_id: int, variant: str | None = None) -> str:
        del label, entity_id
        self.field_variant = variant
        if variant not in {"Epicortical", "In vitro", "Intracerebral"}:
            raise ValueError(
                "Attribute label 'JSON mapping file' matches several attributes."
            )
        return f"att_{variant}"

    def list_files(self, record_id: int, field_key: str, entity_id: int | None = None) -> list[dict]:
        del record_id, entity_id
        self.listed_key = field_key
        return [{"id": 9, "name": "map.json", "checksum": "abc", "size": 2}]

    def download_file(self, file_row: dict) -> bytes:
        del file_row
        return b"{}"


class MappingSubtypeTests(unittest.TestCase):
    def setUp(self) -> None:
        self._cache = tempfile.TemporaryDirectory()
        self._previous = plugin_main._cache_dir
        plugin_main._cache_dir = lambda: Path(self._cache.name)
        plugin_main._FIELD_KEYS.clear()
        plugin_main._FIELD_KEYS_LOADED = False
        plugin_main._REMEMBERED.clear()
        plugin_main._REMEMBERED_LOADED = False
        plugin_main._LOCAL_COPIES.clear()

    def tearDown(self) -> None:
        plugin_main._cache_dir = self._previous
        self._cache.cleanup()

    def test_variant_id_becomes_the_subtype_name(self) -> None:
        api = _Api(None)
        record = PluginRecord(
            id=4,
            entity_id=79,
            display_label="row",
            variant_id=3,
            variant_key="sub_opaque",
            variant_label="",
        )
        self.assertEqual(plugin_main._mapping_subtype(api, record, 79), "Intracerebral")
        self.assertEqual(api.schema_entity, 79)

    def test_ui_label_is_kept(self) -> None:
        api = _Api(None)
        record = PluginRecord(
            id=4,
            entity_id=79,
            display_label="row",
            variant_id=3,
            variant_label="In vitro",
        )
        self.assertEqual(plugin_main._mapping_subtype(api, record, 79), "In vitro")
        self.assertIsNone(api.schema_entity)

    def test_component_target_without_variant_reads_the_mapping_row(self) -> None:
        api = _Api({"id": 11, "entity_id": 79, "variant_id": 1})
        target = {"id": 11, "entity_id": 79}
        path, error = plugin_main._json_path_for_record(
            api,
            11,
            79,
            variant=plugin_main._mapping_subtype(api, target, 79),
            file_name_hint="mapping_11",
        )
        self.assertIsNone(error)
        self.assertTrue(path and Path(path).is_file())
        self.assertEqual(api.field_variant, "Epicortical")
        self.assertEqual(api.listed_key, "att_Epicortical")

    def test_deleted_subtype_is_ignored(self) -> None:
        api = _Api(None)
        self.assertIsNone(plugin_main._subtype_label_for_id(api, 79, 6))


if __name__ == "__main__":
    unittest.main()
