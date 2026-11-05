#!/bin/bash

# Batch evaluation script for wibt-tool
# Iterates through papers and summaries in subfolders and runs evaluation.
# The subfolder name is used as the prompt context.
# Skips files that have already been evaluated.

set -e

# Default contexts if not provided as environment variables
SUMMARY_CONTEXT=${SUMMARY_CONTEXT:-"general"}
FACTUALITY_CONTEXT=${FACTUALITY_CONTEXT:-"general"}

# Root directories
PAPERS_DIR="./papers"
SUMMARIES_DIR="./summaries"
SCORES_DIR="./scores"

# Ensure base directories exist
if [ ! -d "$PAPERS_DIR" ]; then
    echo "Error: Papers directory '$PAPERS_DIR' does not exist."
    exit 1
fi

if [ ! -d "$SUMMARIES_DIR" ]; then
    echo "Error: Summaries directory '$SUMMARIES_DIR' does not exist."
    exit 1
fi

# Create the base scores directory
mkdir -p "$SCORES_DIR"

echo "Starting batch evaluation..."
echo "Summary Context: $SUMMARY_CONTEXT"
echo "Factuality Context: $FACTUALITY_CONTEXT"
echo "----------------------------------------"

# Counters
PROCESSED_COUNT=0
SUCCESS_COUNT=0
ERROR_COUNT=0
SKIPPED_COUNT=0

# Iterate over subdirectories in PAPERS_DIR
for PAPER_SUBDIR in "$PAPERS_DIR"/*; do
    if [ -d "$PAPER_SUBDIR" ]; then
        SUBDIR_NAME=$(basename "$PAPER_SUBDIR")
        echo "Processing context: [$SUBDIR_NAME]"
        
        # Corresponding summary directory
        SUMMARY_SUBDIR="$SUMMARIES_DIR/$SUBDIR_NAME"
        
        # Create scores subdirectory
        SCORE_SUBDIR="$SCORES_DIR/$SUBDIR_NAME"
        mkdir -p "$SCORE_SUBDIR"

        # Check if summary subdirectory exists
        if [ ! -d "$SUMMARY_SUBDIR" ]; then
            echo "  Warning: Summary subfolder '$SUMMARY_SUBDIR' not found. Skipping context '$SUBDIR_NAME'."
            continue
        fi

        # Iterate over .md files in the paper subfolder
        for PAPER_FILE in "$PAPER_SUBDIR"/*.md; do
            # Handle case where no .md files match the glob
            if [ ! -e "$PAPER_FILE" ]; then
                continue
            fi

            FILENAME=$(basename "$PAPER_FILE")
            SUMMARY_FILE="$SUMMARY_SUBDIR/$FILENAME"
            OUTPUT_JSON="$SCORE_SUBDIR/${FILENAME%.md}.json"

            if [ ! -f "$SUMMARY_FILE" ]; then
                echo "  [SKIP] Summary not found for $FILENAME (expected at $SUMMARY_FILE)"
                PROCESSED_COUNT=$((PROCESSED_COUNT + 1))
                continue
            fi

            # Check if results already exist
            if [ -f "$OUTPUT_JSON" ]; then
                echo "  [SKIP] Results already exist: $OUTPUT_JSON"
                SKIPPED_COUNT=$((SKIPPED_COUNT + 1))
                PROCESSED_COUNT=$((PROCESSED_COUNT + 1))
                continue
            fi

            echo "  [Processing] $FILENAME"
            
            # Run the evaluation script
            if uv run apps/cli/evaluate.py \
                -sc "$SUBDIR_NAME" \
                -fc "$SUBDIR_NAME" \
                -i "$PAPER_FILE" \
                -s "$SUMMARY_FILE" \
                -oj "$OUTPUT_JSON"; then
                echo "    [OK] Score saved to $OUTPUT_JSON"
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
            else
                echo "    [ERROR] Failed to evaluate $FILENAME"
                ERROR_COUNT=$((ERROR_COUNT + 1))
            fi
            PROCESSED_COUNT=$((PROCESSED_COUNT + 1))
        done
    fi
done

echo "----------------------------------------"
echo "Batch evaluation finished."
echo "Total Papers/Summaries Processed: $PROCESSED_COUNT"
echo "Successful: $SUCCESS_COUNT"
echo "Skipped (Already Evaluated): $SKIPPED_COUNT"
echo "Errors: $ERROR_COUNT"
