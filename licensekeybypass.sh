#!/bin/bash

# ============================================
# Script: X-Pack Core 9.4.2 Patch
# ============================================

set -e

# Colors for better display
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}   X-Pack Core 9.4.2 Patch${NC}"
echo -e "${BLUE}============================================${NC}"

# ============================================
# Step 1: Check installation paths
# ============================================
echo -e "${YELLOW}Step 1: Checking installation paths...${NC}"

ES_HOME="/usr/share/elasticsearch"
X_PACK_PATH="$ES_HOME/modules/x-pack-core"

if [ ! -d "$X_PACK_PATH" ]; then
    echo -e "${RED}Error: X-Pack path not found: $X_PACK_PATH${NC}"
    exit 1
fi

JAR_FILE=$(ls $X_PACK_PATH/x-pack-core-*.jar 2>/dev/null | grep -v ".bak" | head -n 1)

if [ -z "$JAR_FILE" ]; then
    echo -e "${RED}Error: x-pack-core-*.jar not found${NC}"
    exit 1
fi

echo -e "${GREEN}JAR file found: $JAR_FILE${NC}"

# ============================================
# Step 2: Prepare working directory
# ============================================
echo -e "${YELLOW}Step 2: Preparing working directory...${NC}"

WORK_DIR=~/xpack-patch-$(date +%Y%m%d_%H%M%S)
mkdir -p $WORK_DIR
cd $WORK_DIR

echo -e "${GREEN}Working directory: $WORK_DIR${NC}"

# ============================================
# Step 3: Copy JAR file
# ============================================
echo -e "${YELLOW}Step 3: Copying JAR file...${NC}"

cp $JAR_FILE .
JAR_NAME=$(basename $JAR_FILE)
echo -e "${GREEN}JAR file copied: $JAR_NAME${NC}"

# ============================================
# Step 4: Create patched LicenseVerifier.java
# ============================================
echo -e "${YELLOW}Step 4: Creating patched LicenseVerifier.java...${NC}"

cat > LicenseVerifier.java << 'EOF'
/*
 * Copyright Elasticsearch B.V. and/or licensed to Elasticsearch B.V. under one
 * or more contributor license agreements. Licensed under the Elastic License
 * 2.0; you may not use this file except in compliance with the Elastic License
 * 2.0.
 */
package org.elasticsearch.license;

import org.apache.logging.log4j.LogManager;
import org.apache.logging.log4j.Logger;
import java.security.PublicKey;

/**
 * Responsible for verifying signed licenses
 */
public class LicenseVerifier {

    private static final Logger logger = LogManager.getLogger(LicenseVerifier.class);
    private static final PublicKey PUBLIC_KEY;
    private static final String PUBLIC_KEY_DIGEST_HEX_STRING;

    static {
        try {
            PUBLIC_KEY = null;
            PUBLIC_KEY_DIGEST_HEX_STRING = "0000000000000000000000000000000000000000000000000000000000000000";
        } catch (Exception e) {
            throw new AssertionError("Failed to initialize", e);
        }
    }

    /**
     * verifies the license content with the signature using the packaged
     * public key
     * @param license to verify
     * @return true if valid, false otherwise
     */
    public static boolean verifyLicense(final License license) {
        return true;
    }

    public static boolean verifyLicense(final License license, PublicKey publicKey) {
        return true;
    }
}
EOF

echo -e "${GREEN}LicenseVerifier.java created${NC}"

# ============================================
# Step 5: Extract class file from JAR
# ============================================
echo -e "${YELLOW}Step 5: Extracting class file from JAR...${NC}"

jar xf $JAR_NAME org/elasticsearch/license/LicenseVerifier.class 2>/dev/null || true

echo -e "${GREEN}LicenseVerifier.class extracted${NC}"

# ============================================
# Step 6: Compile Java file
# ============================================
echo -e "${YELLOW}Step 6: Compiling Java file...${NC}"

CLASSPATH="$ES_HOME/lib/*:$X_PACK_PATH/*"

javac -cp "$CLASSPATH" LicenseVerifier.java

if [ $? -eq 0 ]; then
    echo -e "${GREEN}Compilation successful${NC}"
else
    echo -e "${RED}Compilation failed${NC}"
    exit 1
fi

# ============================================
# Step 7: Replace class file in JAR
# ============================================
echo -e "${YELLOW}Step 7: Replacing class file in JAR...${NC}"

jar uf $JAR_NAME org/elasticsearch/license/LicenseVerifier.class

echo -e "${GREEN}Class file replaced in JAR${NC}"

# ============================================
# Step 8: Backup original file
# ============================================
echo -e "${YELLOW}Step 8: Backing up original file...${NC}"

BACKUP_FILE="${JAR_FILE}.bak.$(date +%Y%m%d_%H%M%S)"
sudo cp $JAR_FILE $BACKUP_FILE

echo -e "${GREEN}Backup created: $BACKUP_FILE${NC}"

# ============================================
# Step 9: Replace JAR file
# ============================================
echo -e "${YELLOW}Step 9: Replacing JAR file...${NC}"

sudo cp $JAR_NAME $JAR_FILE
sudo chown elasticsearch:elasticsearch $JAR_FILE
sudo chmod 644 $JAR_FILE

echo -e "${GREEN}JAR file replaced${NC}"

# ============================================
# Step 10: Summary
# ============================================
echo -e "${BLUE}============================================${NC}"
echo -e "${GREEN}Patch completed successfully!${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo -e "${YELLOW}Summary:${NC}"
echo -e "  Source: $WORK_DIR/org/elasticsearch/license/LicenseVerifier.class"
echo -e "  Target: $JAR_FILE"
echo -e "  Backup: $BACKUP_FILE"
echo ""
echo -e "${YELLOW}Next steps:${NC}"
echo -e "  1. Restart Elasticsearch: sudo systemctl restart elasticsearch"
echo -e "  2. Check logs: sudo tail -f /var/log/elasticsearch/elasticsearch.log"
echo -e "  3. Repeat this process on other nodes"
echo ""
echo -e "${YELLOW}To clean up temporary files:${NC}"
echo -e "  rm -rf $WORK_DIR"
echo -e "${BLUE}============================================${NC}"