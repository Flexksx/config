import sys
from pathlib import Path

from code_quality.core.finding import write_findings
from code_quality.shared.ruff import scan_ruff

RULE_ID = "no-empty-exception-handler"
MESSAGE = "Empty exception handler silently discards errors."


if __name__ == "__main__":
    write_findings(
        scan_ruff(
            sys.argv[1:],
            config=Path(__file__).with_name("ruff-config.toml"),
            codes={"S110"},
            rule=RULE_ID,
            message=MESSAGE,
        )
    )
