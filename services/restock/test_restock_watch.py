import importlib.util
import unittest
from pathlib import Path

spec = importlib.util.spec_from_file_location("restock_watch", Path(__file__).with_name("restock-watch.py"))
restock_watch = importlib.util.module_from_spec(spec)
spec.loader.exec_module(restock_watch)


def product(key, in_stock):
    return {key: {"key": key, "in_stock": in_stock}}


class MergeState(unittest.TestCase):
    def test_hidden_product_is_forgotten(self):
        previous = {"symphonylabs:1": True}
        self.assertEqual(restock_watch.merge_state(previous, {}, set()), {})

    def test_failed_shop_keeps_last_state(self):
        previous = {"serapharma:1": True, "symphonylabs:1": True}
        current = product("symphonylabs:1", False)
        self.assertEqual(
            restock_watch.merge_state(previous, current, {"serapharma"}),
            {"serapharma:1": True, "symphonylabs:1": False},
        )


if __name__ == "__main__":
    unittest.main()
