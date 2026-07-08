#!/bin/bash

# ============================================
# اسکریپت پچ X-Pack Core 9.4.2
# ============================================

set -e  # توقف در صورت بروز خطا

# رنگ‌ها برای نمایش بهتر
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}============================================${NC}"
echo -e "${BLUE}   پچ X-Pack Core 9.4.2${NC}"
echo -e "${BLUE}============================================${NC}"

# ============================================
# مرحله ۱: بررسی مسیرهای نصب
# ============================================
echo -e "${YELLOW}مرحله ۱: بررسی مسیرهای نصب...${NC}"

ES_HOME="/usr/share/elasticsearch"
X_PACK_PATH="$ES_HOME/modules/x-pack-core"

if [ ! -d "$X_PACK_PATH" ]; then
    echo -e "${RED}خطا: مسیر X-Pack پیدا نشد: $X_PACK_PATH${NC}"
    exit 1
fi

# پیدا کردن فایل JAR
JAR_FILE=$(ls $X_PACK_PATH/x-pack-core-*.jar 2>/dev/null | grep -v ".bak" | head -n 1)

if [ -z "$JAR_FILE" ]; then
    echo -e "${RED}خطا: فایل x-pack-core-*.jar پیدا نشد${NC}"
    exit 1
fi

echo -e "${GREEN}فایل JAR پیدا شد: $JAR_FILE${NC}"

# ============================================
# مرحله ۲: آماده‌سازی دایرکتوری کار
# ============================================
echo -e "${YELLOW}مرحله ۲: آماده‌سازی دایرکتوری کار...${NC}"

WORK_DIR=~/xpack-patch-$(date +%Y%m%d_%H%M%S)
mkdir -p $WORK_DIR
cd $WORK_DIR

echo -e "${GREEN}دایرکتوری کار: $WORK_DIR${NC}"

# ============================================
# مرحله ۳: کپی فایل JAR
# ============================================
echo -e "${YELLOW}مرحله ۳: کپی فایل JAR...${NC}"

cp $JAR_FILE .
JAR_NAME=$(basename $JAR_FILE)
echo -e "${GREEN}فایل JAR کپی شد: $JAR_NAME${NC}"

# ============================================
# مرحله ۴: ایجاد فایل LicenseVerifier.java تغییر یافته
# ============================================
echo -e "${YELLOW}مرحله ۴: ایجاد فایل LicenseVerifier.java تغییر یافته...${NC}"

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

echo -e "${GREEN}فایل LicenseVerifier.java ایجاد شد${NC}"

# ============================================
# مرحله ۵: استخراج فایل کلاس از JAR (برای کامپایل)
# ============================================
echo -e "${YELLOW}مرحله ۵: استخراج فایل کلاس از JAR...${NC}"

jar xf $JAR_NAME org/elasticsearch/license/LicenseVerifier.class 2>/dev/null || true

echo -e "${GREEN}فایل LicenseVerifier.class استخراج شد${NC}"

# ============================================
# مرحله ۶: کامپایل فایل جاوا
# ============================================
echo -e "${YELLOW}مرحله ۶: کامپایل فایل جاوا...${NC}"

# پیدا کردن مسیر کلاس‌ها
CLASSPATH="$ES_HOME/lib/*:$X_PACK_PATH/*"

javac -cp "$CLASSPATH" LicenseVerifier.java

if [ $? -eq 0 ]; then
    echo -e "${GREEN}کامپایل با موفقیت انجام شد${NC}"
else
    echo -e "${RED}خطا در کامپایل${NC}"
    exit 1
fi

# ============================================
# مرحله ۷: جایگزینی فایل کلاس در JAR
# ============================================
echo -e "${YELLOW}مرحله ۷: جایگزینی فایل کلاس در JAR...${NC}"

jar uf $JAR_NAME org/elasticsearch/license/LicenseVerifier.class

echo -e "${GREEN}فایل کلاس در JAR جایگزین شد${NC}"

# ============================================
# مرحله ۸: پشتیبان‌گیری از فایل اصلی
# ============================================
echo -e "${YELLOW}مرحله ۸: پشتیبان‌گیری از فایل اصلی...${NC}"

BACKUP_FILE="${JAR_FILE}.bak.$(date +%Y%m%d_%H%M%S)"
sudo cp $JAR_FILE $BACKUP_FILE

echo -e "${GREEN}پشتیبان گرفته شد: $BACKUP_FILE${NC}"

# ============================================
# مرحله ۹: جایگزینی فایل JAR
# ============================================
echo -e "${YELLOW}مرحله ۹: جایگزینی فایل JAR...${NC}"

sudo cp $JAR_NAME $JAR_FILE
sudo chown elasticsearch:elasticsearch $JAR_FILE
sudo chmod 644 $JAR_FILE

echo -e "${GREEN}فایل JAR جایگزین شد${NC}"

# ============================================
# مرحله ۱۰: خلاصه عملیات
# ============================================
echo -e "${BLUE}============================================${NC}"
echo -e "${GREEN}✅ پچ با موفقیت انجام شد!${NC}"
echo -e "${BLUE}============================================${NC}"
echo ""
echo -e "${YELLOW}خلاصه عملیات:${NC}"
echo -e "  فایل مبدا: $WORK_DIR/org/elasticsearch/license/LicenseVerifier.class"
echo -e "  فایل مقصد: $JAR_FILE"
echo -e "  پشتیبان:   $BACKUP_FILE"
echo ""
echo -e "${YELLOW}مراحل بعدی:${NC}"
echo -e "  ۱. ری‌استارت Elasticsearch: sudo systemctl restart elasticsearch"
echo -e "  ۲. بررسی لاگ‌ها: sudo tail -f /var/log/elasticsearch/elasticsearch.log"
echo -e "  ۳. این کار را روی سایر نودها تکرار کنید"
echo ""
echo -e "${YELLOW}برای پاک کردن فایل‌های موقت:${NC}"
echo -e "  rm -rf $WORK_DIR"
echo -e "${BLUE}============================================${NC}"
