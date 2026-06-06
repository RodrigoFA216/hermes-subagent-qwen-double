---
name: graphify
description: Knowledge graph navigation for codebases using graphify. Use before answering architecture questions, navigating large repos, or after modifying code to keep the graph current.
user-invocable: true
---

# Graphify — Codebase Knowledge Graph

Use graphify to understand codebase architecture before diving into files.

## When to Use

- Before answering architecture or design questions about a codebase
- When asked "how does X work?" or "where is Y defined?" in a large project
- After modifying code files to keep the graph current

## Rules

1. **Before architecture/codebase questions**: read `graphify-out/GRAPH_REPORT.md` for god nodes and community structure
2. **If `graphify-out/wiki/index.md` exists**: navigate the wiki instead of reading raw files — it's pre-indexed
3. **After modifying code**: run `graphify update .` to refresh (AST-only, no API cost, fast)

## Commands

```bash
# Initialize graph for a project (run once)
graphify init .

# Update after code changes
graphify update .

# View the report
cat graphify-out/GRAPH_REPORT.md

# Navigate wiki (if available)
cat graphify-out/wiki/index.md
```

## Reading the Graph Report

- **God nodes**: files with the highest connectivity — understand these first
- **Communities**: clusters of related files — shows module boundaries
- **Edges**: dependencies between files

## Install

```bash
pip install graphify
# or
uvx graphify
```

Source: https://github.com/safishamsi/graphify (v8)

$ARGUMENTS
