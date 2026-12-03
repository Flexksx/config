import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("check-markdown-list-introductions.py")
SPEC = importlib.util.spec_from_file_location("markdown_list_introductions", SCRIPT)
module = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(module)


class ListIntroductionTests(unittest.TestCase):
    def test_markdown_blocks(self):
        markdown = """# Direct

- First
- Second

## Introduced

These are the steps:

- First

## Code

```markdown
# Example

- Example
```

## Ordered

1. First

Setext heading
--------------

* Item

> ## Quoted
>
> - Item
"""
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "example.md"
            path.write_text(markdown)
            self.assertEqual(module.check_file(path), [3, 27, 31])


if __name__ == "__main__":
    unittest.main()
