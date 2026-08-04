# Project Checks

## 1) Core Logic Checks

Runs lightweight checks for:
- `TSVParser` parsing behavior
- `GameEngine` round generation and answer normalization

```bash
scripts/run_core_checks.sh
```

## 2) Dataset Validation

Validates:
- required TSV columns
- duplicate `file` references
- missing image files referenced by TSV
- unreferenced image files on disk

```bash
swift scripts/validate_dataset.swift
```

Optional custom root path:

```bash
swift scripts/validate_dataset.swift /path/to/project/root
```

## 3) Combined Quality Checks

Runs core checks + dataset validation in sequence:

```bash
scripts/run_quality_checks.sh
```
