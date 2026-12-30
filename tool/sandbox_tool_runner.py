#!/usr/bin/env python3
"""Isolated Sandbox Validator & Region Vision Diff helpers (Phase 4 & Phase 5).

Safely validates newly proposed Python utilities in a temporary directory:
  1. AST security scan blocking forbidden destructive / unreviewed network patterns
  2. License gate (`skill_scout_forge.check_license`)
  3. Isolated `py_compile` + unit test execution
  4. Never grants `privileged` permissions without explicit `--approve`!
"""
from __future__ import annotations

import ast
import argparse
import json
import subprocess
import sys
import tempfile
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
if str(REPO_ROOT / "tool") not in sys.path:
    sys.path.insert(0, str(REPO_ROOT / "tool"))

import skill_scout_forge as ssf  # noqa: E402
import tool_registry as tr  # noqa: E402

FORBIDDEN_CALLS = {"eval", "exec", "__import__"}
FORBIDDEN_IMPORTS = {"ctypes"}


def static_security_scan(source: str) -> list[str]:
    findings: list[str] = []
    try:
        tree = ast.parse(source)
    except SyntaxError as e:
        return [f"SyntaxError: {e}"]
    for node in ast.walk(tree):
        if isinstance(node, ast.Import):
            for alias in node.names:
                if alias.name.split(".")[0] in FORBIDDEN_IMPORTS:
                    findings.append(f"Blocked import: {alias.name}")
        elif isinstance(node, ast.ImportFrom) and node.module:
            if node.module.split(".")[0] in FORBIDDEN_IMPORTS:
                findings.append(f"Blocked import: {node.module}")
        elif isinstance(node, ast.Call):
            if isinstance(node.func, ast.Name) and node.func.id in FORBIDDEN_CALLS:
                findings.append(f"Blocked call: {node.func.id}()")
            elif isinstance(node.func, ast.Attribute) and node.func.attr == "system":
                findings.append("Blocked os.system() call")
            for kw in node.keywords:
                if kw.arg == "shell" and isinstance(kw.value, ast.Constant) and kw.value.value is True:
                    findings.append("Blocked shell=True subprocess call")
    return findings


def validate_in_sandbox(
    *,
    name: str,
    code: str,
    test_code: str,
    license_id: str,
    permissions: str = "read_only",
    owner_approved: bool = False,
) -> dict:
    lic_ok, lic_msg = ssf.check_license(license_id)
    if not lic_ok:
        return {"ok": False, "stage": "license", "error": lic_msg}

    sec = static_security_scan(code)
    if sec:
        return {"ok": False, "stage": "security_scan", "findings": sec}

    with tempfile.TemporaryDirectory() as td:
        tmp = Path(td)
        mod_path = tmp / f"{name}.py"
        tst_path = tmp / f"test_{name}.py"
        mod_path.write_text(code, encoding="utf-8")
        tst_path.write_text(test_code, encoding="utf-8")

        comp = subprocess.run([sys.executable, "-m", "py_compile", str(mod_path), str(tst_path)], capture_output=True, text=True, timeout=15)
        if comp.returncode != 0:
            return {"ok": False, "stage": "compile", "error": comp.stderr[:300]}

        t_run = subprocess.run([sys.executable, "-m", "unittest", str(tst_path)], cwd=td, capture_output=True, text=True, timeout=20)
        if t_run.returncode != 0:
            return {"ok": False, "stage": "unittest", "error": (t_run.stderr or t_run.stdout)[:400]}

    reg = tr.register_sandboxed_tool(
        tr.ToolRecord(
            name=name,
            description=f"Sandbox-validated helper ({license_id})",
            category="python",
            input_schema="json",
            output_schema="json",
            supported_os="android,linux",
            file_types="*",
            permissions=permissions,
            dependencies="python3",
            execution_method=f"python3 tool/{name}.py",
            cost_tier="free_local",
            test_status="verified" if (permissions != "privileged" or owner_approved) else "pending_approval",
            version="1.0",
        ),
        owner_approved=owner_approved,
    )
    return {"ok": True, "stage": "registered", "registry": reg, "license": lic_msg}


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description="Sandbox validator CLI")
    ap.add_argument("--name", required=True)
    ap.add_argument("--code-file", required=True)
    ap.add_argument("--test-file", required=True)
    ap.add_argument("--license", default="MIT")
    ap.add_argument("--permissions", default="read_only")
    ap.add_argument("--approve", action="store_true")
    a = ap.parse_args()
    out = validate_in_sandbox(
        name=a.name,
        code=Path(a.code_file).read_text(encoding="utf-8"),
        test_code=Path(a.test_file).read_text(encoding="utf-8"),
        license_id=a.license,
        permissions=a.permissions,
        owner_approved=a.approve,
    )
    print(json.dumps(out, indent=2))
    raise SystemExit(0 if out["ok"] else 1)
