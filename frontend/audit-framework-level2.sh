#!/bin/bash

set -e

REPORT="framework-audit-level2.txt"

echo "==========================================" > "$REPORT"
echo " ERP FRAMEWORK LEVEL 2 AUDIT" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "" >> "$REPORT"

date >> "$REPORT"
echo "" >> "$REPORT"

ROOT="src/shared"

if [ ! -d "$ROOT" ]; then
    echo "Folder $ROOT tidak ditemukan."
    exit 1
fi

audit_section () {

DIR="$1"
TITLE="$2"

if [ ! -d "$DIR" ]; then
    return
fi

echo "" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "$TITLE" >> "$REPORT"
echo "==========================================" >> "$REPORT"

echo "" >> "$REPORT"
echo "DIRECTORY" >> "$REPORT"
find "$DIR" -type d | sort >> "$REPORT"

echo "" >> "$REPORT"
echo "FILES" >> "$REPORT"
find "$DIR" -type f | sort >> "$REPORT"

echo "" >> "$REPORT"
echo "EXPORTS" >> "$REPORT"
grep -R "export " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "IMPORTS" >> "$REPORT"
grep -R "^import " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "CLASSES" >> "$REPORT"
grep -R "class " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "INTERFACES" >> "$REPORT"
grep -R "interface " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "TYPES" >> "$REPORT"
grep -R "^type " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "ENUMS" >> "$REPORT"
grep -R "enum " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "FUNCTIONS" >> "$REPORT"
grep -R "function " "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "HOOKS" >> "$REPORT"
grep -R "use[A-Z]" "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "PROVIDERS" >> "$REPORT"
grep -R "Provider" "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "CONTEXTS" >> "$REPORT"
grep -R "createContext" "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "TODO / FIXME" >> "$REPORT"
grep -R "TODO\|FIXME" "$DIR" --include="*.ts" --include="*.tsx" || true >> "$REPORT"

echo "" >> "$REPORT"
echo "==========================================" >> "$REPORT"

}

audit_section src/shared/platform Platform
audit_section src/shared/layouts Layout
audit_section src/shared/navigation Navigation
audit_section src/shared/workspace Workspace
audit_section src/shared/theme Theme
audit_section src/shared/modules Modules
audit_section src/shared/plugins Plugins
audit_section src/shared/container Container
audit_section src/shared/events Events
audit_section src/shared/commands Commands

echo "" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "GLOBAL DUPLICATE FILE NAMES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src -type f \
| sed 's#.*/##' \
| sort \
| uniq -d >> "$REPORT"

echo "" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "INDEX FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src -name "index.ts" | sort >> "$REPORT"

echo "" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "LEVEL 2 AUDIT COMPLETE" >> "$REPORT"
echo "==========================================" >> "$REPORT"

echo ""
echo "=========================================="
echo " Level 2 Audit Complete"
echo "=========================================="
echo ""
echo "Report : $REPORT"