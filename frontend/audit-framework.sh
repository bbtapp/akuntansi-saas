#!/bin/bash

set -e

REPORT="framework-audit-report.txt"

echo "==========================================" > "$REPORT"
echo " ERP FRAMEWORK AUDIT REPORT" >> "$REPORT"
echo "==========================================" >> "$REPORT"
echo "" >> "$REPORT"

echo "Tanggal :" >> "$REPORT"
date >> "$REPORT"

echo "" >> "$REPORT"

########################################
# ROOT
########################################

echo "==========================================" >> "$REPORT"
echo "ROOT PROJECT" >> "$REPORT"
echo "==========================================" >> "$REPORT"

pwd >> "$REPORT"

echo "" >> "$REPORT"

########################################
# FILE
########################################

echo "==========================================" >> "$REPORT"
echo "ROOT FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

ls -lah >> "$REPORT"

echo "" >> "$REPORT"

########################################
# SRC
########################################

if [ -d src ]; then

echo "==========================================" >> "$REPORT"
echo "SRC STRUCTURE" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src -type d | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# SHARED
########################################

if [ -d src/shared ]; then

echo "==========================================" >> "$REPORT"
echo "SHARED STRUCTURE" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared -type d | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# PLATFORM
########################################

if [ -d src/shared/platform ]; then

echo "==========================================" >> "$REPORT"
echo "PLATFORM FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/platform -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# LAYOUT
########################################

if [ -d src/shared/layouts ]; then

echo "==========================================" >> "$REPORT"
echo "LAYOUT FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/layouts -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# NAVIGATION
########################################

if [ -d src/shared/navigation ]; then

echo "==========================================" >> "$REPORT"
echo "NAVIGATION FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/navigation -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# WORKSPACE
########################################

if [ -d src/shared/workspace ]; then

echo "==========================================" >> "$REPORT"
echo "WORKSPACE FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/workspace -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# THEME
########################################

if [ -d src/shared/theme ]; then

echo "==========================================" >> "$REPORT"
echo "THEME FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/theme -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# MODULE
########################################

if [ -d src/shared/modules ]; then

echo "==========================================" >> "$REPORT"
echo "MODULE FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/modules -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# PLUGIN
########################################

if [ -d src/shared/plugins ]; then

echo "==========================================" >> "$REPORT"
echo "PLUGIN FILES" >> "$REPORT"
echo "==========================================" >> "$REPORT"

find src/shared/plugins -type f | sort >> "$REPORT"

fi

echo "" >> "$REPORT"

########################################
# TOTAL
########################################

echo "==========================================" >> "$REPORT"
echo "STATISTICS" >> "$REPORT"
echo "==========================================" >> "$REPORT"

echo "" >> "$REPORT"

echo "Directory Count :" >> "$REPORT"
find src -type d | wc -l >> "$REPORT"

echo "" >> "$REPORT"

echo "File Count :" >> "$REPORT"
find src -type f | wc -l >> "$REPORT"

echo "" >> "$REPORT"

echo "==========================================" >> "$REPORT"
echo "AUDIT COMPLETE" >> "$REPORT"
echo "==========================================" >> "$REPORT"

echo ""
echo "=========================================="
echo " Framework Audit Complete"
echo "=========================================="
echo ""
echo "Report : $REPORT"