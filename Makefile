#
# Useful targets:
# - all                   - build everything
# - iOS                   - build everything for iOS
# - tvOS                  - build everything for tvOS
# - watchOS               - build everything for watchOS
# - visionOS              - build everything for visionOS
# - BZip2                 - build BZip2 for all platforms
# - BZip2-iOS             - build BZip2 for iOS
# - BZip2-MacCatalyst     - build BZip2 for MacCatalyst
# - BZip2-tvOS            - build BZip2 for tvOS
# - BZip2-watchOS         - build BZip2 for watchOS
# - BZip2-visionOS        - build BZip2 for visionOS
# - XZ                    - build XZ for all platforms
# - XZ-iOS                - build XZ for iOS
# - XZ-MacCatalyst        - build XZ for MacCatalyst
# - XZ-tvOS               - build XZ for tvOS
# - XZ-watchOS            - build XZ for watchOS
# - XZ-visionOS           - build XZ for xrOS
# - OpenSSL               - build OpenSSL for all platforms
# - OpenSSL-iOS           - build OpenSSL for iOS
# - OpenSSL-MacCatalyst   - build OpenSSL for MacCatalyst
# - OpenSSL-tvOS          - build OpenSSL for tvOS
# - OpenSSL-watchOS       - build OpenSSL for watchOS
# - OpenSSL-visionOS      - build OpenSSL for visionOS
# - mpdecimal             - build mpdecimal for all platforms
# - mpdecimal-iOS         - build mpdecimal for iOS
# - mpdecimal-MacCatalyst - build mpdecimal for MacCatalyst
# - mpdecimal-tvOS        - build mpdecimal for tvOS
# - mpdecimal-watchOS     - build mpdecimal for watchOS
# - mpdecimal-visionOS    - build mpdecimal for visionOS
# - zstd-iOS              - build zstd for iOS
# - zstd-MacCatalyst      - build zstd for MacCatalyst
# - zstd-tvOS             - build zstd for tvOS
# - zstd-watchOS          - build zstd for watchOS
# - zstd-visionOS         - build zstd for visionOS
# - libFFI-iOS            - build libFFI for iOS
# - libFFI-MacCatalyst    - build libFFI for MacCatalyst
# - libFFI-tvOS           - build libFFI for tvOS
# - libFFI-watchOS        - build libFFI for watchOS
# - libFFI-visionOS       - build libFFI for visionOS

# Current directory
PROJECT_DIR=$(shell pwd)

# Supported OS and products
PRODUCTS=BZip2 XZ OpenSSL libFFI
OS_LIST=iOS MacCatalyst tvOS watchOS visionOS

# The versions to compile by default.
# In practice, these should be
# This can be overwritten at build time:
# e.g., `make iOS BZIP2_VERSION=1.2.3`

BUILD_NUMBER=custom

BZIP2_VERSION=1.0.8

XZ_VERSION=5.8.5

# Preference is to use OpenSSL 3; however, Cryptography 3.4.8 (and
# probably some other packages as well) only works with 1.1.1, so
# we need to preserve the ability to build the older OpenSSL (for now...)
OPENSSL_VERSION=3.5.5
# OPENSSL_VERSION=1.1.1w
# The Series is the first 2 digits of the version number. (e.g., 1.1.1w -> 1.1)
OPENSSL_SERIES=$(shell echo $(OPENSSL_VERSION) | grep -Eo "\d+\.\d+")

MPDECIMAL_VERSION=4.0.0

ZSTD_VERSION=1.5.7

LIBFFI_VERSION=3.4.7

CURL_FLAGS=--disable --fail --location --create-dirs --progress-bar

# iOS targets
TARGETS-iOS=iphonesimulator.x86_64 iphonesimulator.arm64 iphoneos.arm64
TRIPLE_OS-iOS=ios
TRIPLE_SUFFIX-iphonesimulator=-simulator
VERSION_MIN-iOS=13.0
CFLAGS-iOS=-mios-version-min=$(VERSION_MIN-iOS)
LIBFFI_HEADER_DIR-iOS=ios

# MacCatalyst targets
TARGETS-MacCatalyst=macabi.x86_64 macabi.arm64
TRIPLE_OS-MacCatalyst=ios
TRIPLE_SUFFIX-macabi=-macabi
VERSION_MIN-MacCatalyst=14.2
CFLAGS-MacCatalyst=-mios-version-min=$(VERSION_MIN-MacCatalyst)
LIBFFI_HEADER_DIR-MacCatalyst=macabi

# tvOS targets
TARGETS-tvOS=appletvsimulator.x86_64 appletvsimulator.arm64 appletvos.arm64
TRIPLE_OS-tvOS=tvos
TRIPLE_SUFFIX-appletvsimulator=-simulator
VERSION_MIN-tvOS=9.0
CFLAGS-tvOS=-mtvos-version-min=$(VERSION_MIN-tvOS)
PYTHON_CONFIGURE-tvOS=ac_cv_func_sigaltstack=no
LIBFFI_HEADER_DIR-tvOS=tvos

# visionOS targets
TARGETS-visionOS=xrsimulator.arm64 xros.arm64
TRIPLE_OS-visionOS=xros
TRIPLE_SUFFIX-xrsimulator=-simulator
VERSION_MIN-visionOS=2.0
# visionOS doesn't expose -mxros-version-min or similar; it uses the version
# number in the -target triple, or a definition like:
# CFLAGS-visionOS=-arch arm64 -mtargetos=xros$(VERSION_MIN-visionOS)
# For consistency with existing tooling, we use the -target form.
PYTHON_CONFIGURE-visionOS=ac_cv_func_sigaltstack=no
LIBFFI_HEADER_DIR-visionOS=xros

# watchOS targets
TARGETS-watchOS=watchsimulator.x86_64 watchsimulator.arm64 watchos.arm64_32
TRIPLE_OS-watchOS=watchos
TRIPLE_SUFFIX-watchsimulator=-simulator
VERSION_MIN-watchOS=4.0
CFLAGS-watchOS=-mwatchos-version-min=$(VERSION_MIN-watchOS)
PYTHON_CONFIGURE-watchOS=ac_cv_func_sigaltstack=no
LIBFFI_HEADER_DIR-watchOS=watchos

# The architecture of the machine doing the build
HOST_ARCH=$(shell uname -m)

# Force the path to be minimal. This ensures that anything in the user environment
# (in particular, homebrew and user-provided Python installs) aren't inadvertently
# linked into the support package.
PATH=/usr/bin:/bin:/usr/sbin:/sbin:/Library/Apple/usr/bin

.PHONY: all clean distclean

# Build for all operating systems
all: $(OS_LIST)

# Clean all builds
clean:
	rm -rf build install dist

# Full clean - includes all downloaded products
distclean: clean
	rm -rf downloads

###########################################################################
# Setup: BZip2
###########################################################################

# Download original BZip2 source code archive.
downloads/bzip2-$(BZIP2_VERSION).tar.gz:
	@echo ">>> Download BZip2 sources"
	curl $(CURL_FLAGS) -o $@ \
		https://sourceware.org/pub/bzip2/$(notdir $@)

###########################################################################
# Setup: XZ (LZMA)
###########################################################################

# Download original XZ source code archive.
downloads/xz-$(XZ_VERSION).tar.gz:
	@echo ">>> Download XZ sources"
	curl $(CURL_FLAGS) -o $@ \
		https://github.com/tukaani-project/xz/releases/download/v$(XZ_VERSION)/$(notdir $@)

###########################################################################
# Setup: OpenSSL
# These build instructions adapted from the scripts developed by
# Felix Shchulze (@x2on) https://github.com/x2on/OpenSSL-for-iPhone
###########################################################################

# Download original OpenSSL source code archive.
downloads/openssl-$(OPENSSL_VERSION).tar.gz:
	@echo ">>> Download OpenSSL sources"
ifeq ($(OPENSSL_SERIES),1.1)
	curl $(CURL_FLAGS) -o $@ \
		https://github.com/openssl/openssl/releases/download/OpenSSL_$(shell echo $(OPENSSL_VERSION) | sed "s/\./_/g")/$(notdir $@)
else
	curl $(CURL_FLAGS) -o $@ \
		https://github.com/openssl/openssl/releases/download/openssl-$(OPENSSL_VERSION)/$(notdir $@)
endif

###########################################################################
# Setup: mpdecimal
###########################################################################

# Download original mpdecimal source code archive.
downloads/mpdecimal-$(MPDECIMAL_VERSION).tar.gz:
	@echo ">>> Download mpdecimal sources"
	curl $(CURL_FLAGS) -o $@ \
		https://www.bytereef.org/software/mpdecimal/releases/mpdecimal-$(MPDECIMAL_VERSION).tar.gz

###########################################################################
# Setup: zstd
###########################################################################

# Download original zstd source code archive.
downloads/zstd-$(ZSTD_VERSION).tar.gz:
	@echo ">>> Download zstd sources"
	curl $(CURL_FLAGS) -o $@ \
		https://github.com/facebook/zstd/releases/download/v$(ZSTD_VERSION)/zstd-$(ZSTD_VERSION).tar.gz

###########################################################################
# Setup: libFFI
###########################################################################

# Download original libFFI source code archive.
downloads/libffi-$(LIBFFI_VERSION).tar.gz:
	@echo ">>> Download libFFI sources"
	curl $(CURL_FLAGS) -o $@ \
		https://github.com/libffi/libffi/releases/download/v$(LIBFFI_VERSION)/$(notdir $@)

###########################################################################
# Build for specified target (from $(TARGETS-*))
###########################################################################
#
# Parameters:
# - $1 - target (e.g., iphonesimulator.x86_64, iphoneos.arm64)
# - $2 - OS (e.g., iOS, tvOS)
#
###########################################################################
define build-target
target=$1
os=$2

# $(target) can be broken up into is composed of $(ABI).$(ARCH)
ABI-$(target)=$$(basename $(target))
SDK-$(target)=$$(subst macabi,macosx,$$(basename $(target)))
ARCH-$(target)=$$(subst .,,$$(suffix $(target)))

TARGET_TRIPLE-$(target)=$$(ARCH-$(target))-apple-$$(TRIPLE_OS-$(os))$$(VERSION_MIN-$(os))$$(TRIPLE_SUFFIX-$$(ABI-$(target)))

SDK_ROOT-$(target)=$$(shell xcrun --sdk $$(SDK-$(target)) --show-sdk-path)
CC-$(target)=xcrun --sdk $$(SDK-$(target)) clang -target $$(TARGET_TRIPLE-$(target))
AS-$(target)=xcrun --sdk $$(SDK-$(target)) as -target $$(TARGET_TRIPLE-$(target))
CXX-$(target)=xcrun --sdk $$(SDK-$(target)) clang++ -target $$(TARGET_TRIPLE-$(target))
CFLAGS-$(target)=\
	--sysroot=$$(SDK_ROOT-$(target)) \
	$$(CFLAGS-$(os))
LDFLAGS-$(target)=\
	-isysroot $$(SDK_ROOT-$(target)) \
	$$(CFLAGS-$(os))

###########################################################################
# Target: BZip2
###########################################################################

BZIP2_SRCDIR-$(target)=build/$(os)/$(target)/bzip2-$(BZIP2_VERSION)
BZIP2_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/bzip2-$(BZIP2_VERSION)
BZIP2_LIB-$(target)=$$(BZIP2_INSTALL-$(target))/lib/libbz2.a
BZIP2_DIST-$(target)=dist/bzip2-$(BZIP2_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(BZIP2_SRCDIR-$(target))/Makefile: downloads/bzip2-$(BZIP2_VERSION).tar.gz
	@echo ">>> Unpack BZip2 sources for $(target)"
	mkdir -p $$(BZIP2_SRCDIR-$(target))
	tar zxf $$< --strip-components 1 -C $$(BZIP2_SRCDIR-$(target))
	# Touch the makefile to ensure that Make identifies it as up to date.
	touch $$(BZIP2_SRCDIR-$(target))/Makefile

$$(BZIP2_LIB-$(target)): $$(BZIP2_SRCDIR-$(target))/Makefile
	@echo ">>> Build BZip2 for $(target)"
	cd $$(BZIP2_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		make install \
			PREFIX="$$(BZIP2_INSTALL-$(target))" \
			CC="$$(CC-$(target))" \
			CFLAGS="$$(CFLAGS-$(target))" \
			LDFLAGS="$$(LDFLAGS-$(target))" \
			2>&1 | tee -a ../bzip2-$(BZIP2_VERSION).build.log

$$(BZIP2_DIST-$(target)): $$(BZIP2_LIB-$(target))
	@echo ">>> Build BZip2 distribution for $(target)"
	mkdir -p dist

	cd $$(BZIP2_INSTALL-$(target)) && tar zcvf $(PROJECT_DIR)/$$(BZIP2_DIST-$(target)) lib include

.PHONY: BZip2-$(target)
BZip2-$(target): $$(BZIP2_DIST-$(target))

###########################################################################
# Target: XZ (LZMA)
###########################################################################

XZ_SRCDIR-$(target)=build/$(os)/$(target)/xz-$(XZ_VERSION)
XZ_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/xz-$(XZ_VERSION)
XZ_LIB-$(target)=$$(XZ_INSTALL-$(target))/lib/liblzma.a
XZ_DIST-$(target)=dist/xz-$(XZ_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(XZ_SRCDIR-$(target))/configure: downloads/xz-$(XZ_VERSION).tar.gz
	@echo ">>> Unpack XZ sources for $(target)"
	mkdir -p $$(XZ_SRCDIR-$(target))
	tar zxf $$< --strip-components 1 -C $$(XZ_SRCDIR-$(target))
	# Patch the source to add support for new platforms
	cd $$(XZ_SRCDIR-$(target)) && patch -p1 < $(PROJECT_DIR)/patch/xz.patch
	# Touch the configure script to ensure that Make identifies it as up to date.
	touch $$(XZ_SRCDIR-$(target))/configure

$$(XZ_SRCDIR-$(target))/Makefile: $$(XZ_SRCDIR-$(target))/configure
	# Configure the build
	cd $$(XZ_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		./configure \
			CC="$$(CC-$(target))" \
			CFLAGS="$$(CFLAGS-$(target))" \
			LDFLAGS="$$(LDFLAGS-$(target))" \
			--disable-shared \
			--enable-static \
			--host=$$(TARGET_TRIPLE-$(target)) \
			--build=$(HOST_ARCH)-apple-darwin \
			--prefix="$$(XZ_INSTALL-$(target))" \
			2>&1 | tee -a ../xz-$(XZ_VERSION).config.log

$$(XZ_LIB-$(target)): $$(XZ_SRCDIR-$(target))/Makefile
	@echo ">>> Build and install XZ for $(target)"
	cd $$(XZ_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		make install \
			2>&1 | tee -a ../xz-$(XZ_VERSION).build.log

$$(XZ_DIST-$(target)): $$(XZ_LIB-$(target))
	@echo ">>> Build XZ distribution for $(target)"
	mkdir -p dist

	cd $$(XZ_INSTALL-$(target)) && tar zcvf $(PROJECT_DIR)/$$(XZ_DIST-$(target)) lib include

.PHONY: XZ-$(target)
XZ-$(target): $$(XZ_DIST-$(target))

###########################################################################
# Target: OpenSSL
###########################################################################

OPENSSL_SRCDIR-$(target)=build/$(os)/$(target)/openssl-$(OPENSSL_VERSION)
OPENSSL_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/openssl-$(OPENSSL_VERSION)
OPENSSL_SSL_LIB-$(target)=$$(OPENSSL_INSTALL-$(target))/lib/libssl.a
OPENSSL_SSL_XCPRIVACY-$(target)=$$(OPENSSL_INSTALL-$(target))/share/OpenSSL.xcprivacy
OPENSSL_DIST-$(target)=dist/openssl-$(OPENSSL_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(OPENSSL_SRCDIR-$(target))/Configure: downloads/openssl-$(OPENSSL_VERSION).tar.gz
	@echo ">>> Unpack and configure OpenSSL sources for $(target)"
	mkdir -p $$(OPENSSL_SRCDIR-$(target))
	tar zxf $$< --strip-components 1 -C $$(OPENSSL_SRCDIR-$(target))

ifeq ($(OPENSSL_SERIES),1.1)
	# Patch OpenSSL 1.1.X sources
	sed -ie 's/define HAVE_FORK 1/define HAVE_FORK 0/' $$(OPENSSL_SRCDIR-$(target))/apps/speed.c
	sed -ie 's/define HAVE_FORK 1/define HAVE_FORK 0/' $$(OPENSSL_SRCDIR-$(target))/apps/ocsp.c
else
	# Patch OpenSSL 3.X.X sources
	sed -ie 's/define HAVE_FORK 1/define HAVE_FORK 0/' $$(OPENSSL_SRCDIR-$(target))/apps/include/http_server.h
	sed -ie 's/define HAVE_FORK 1/define HAVE_FORK 0/' $$(OPENSSL_SRCDIR-$(target))/apps/speed.c
endif

	# Touch the Configure script to ensure that Make identifies it as up to date.
	touch $$(OPENSSL_SRCDIR-$(target))/Configure


$$(OPENSSL_SRCDIR-$(target))/is_configured: $$(OPENSSL_SRCDIR-$(target))/Configure
	# Configure the OpenSSL build
	cd $$(OPENSSL_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		CC="$$(CC-$(target)) $$(CFLAGS-$(target))" \
		CROSS_TOP="$$(dir $$(SDK_ROOT-$(target))).." \
		CROSS_SDK="$$(notdir $$(SDK_ROOT-$(target)))" \
		./Configure iphoneos-cross no-asm no-tests \
			--prefix="$$(OPENSSL_INSTALL-$(target))" \
			--openssldir=/etc/ssl \
			2>&1 | tee -a ../openssl-$(OPENSSL_VERSION).config.log

	# The OpenSSL Makefile is... interesting. Invoking `make all` or `make
	# install` *modifies the Makefile*. Therefore, we can't use the Makefile as
	# a build dependency, because building/installing dirties the target that
	# was used as a dependency. To compensate, create a dummy file as a marker
	# for whether OpenSSL has been configured, and use *that* as a reference.
	date > $$(OPENSSL_SRCDIR-$(target))/is_configured

$$(OPENSSL_SRCDIR-$(target))/libssl.a: $$(OPENSSL_SRCDIR-$(target))/is_configured
	@echo ">>> Build OpenSSL for $(target)"
	# OpenSSL's `all` target modifies the Makefile;
	# use the raw targets that make up all and it's dependencies
	cd $$(OPENSSL_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		CC="$$(CC-$(target)) $$(CFLAGS-$(target))" \
		CROSS_TOP="$$(dir $$(SDK_ROOT-$(target))).." \
		CROSS_SDK="$$(notdir $$(SDK_ROOT-$(target)))" \
		make build_sw \
			2>&1 | tee -a ../openssl-$(OPENSSL_VERSION).build.log

$$(OPENSSL_SSL_LIB-$(target)): $$(OPENSSL_SRCDIR-$(target))/libssl.a
	@echo ">>> Install OpenSSL for $(target)"
	# Install just the software (not the docs)
	cd $$(OPENSSL_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		CC="$$(CC-$(target)) $$(CFLAGS-$(target))" \
		CROSS_TOP="$$(dir $$(SDK_ROOT-$(target))).." \
		CROSS_SDK="$$(notdir $$(SDK_ROOT-$(target)))" \
		make install_sw \
			2>&1 | tee -a ../openssl-$(OPENSSL_VERSION).install.log

$$(OPENSSL_SSL_XCPRIVACY-$(target)): $$(OPENSSL_SRCDIR-$(target))/libssl.a
	@echo ">>> Install xcprivacy file for $(target)"
	mkdir -p $$(OPENSSL_INSTALL-$(target))/share
	cp $$(OPENSSL_SRCDIR-$(target))/os-dep/Apple/PrivacyInfo.xcprivacy $$(OPENSSL_SSL_XCPRIVACY-$(target))

$$(OPENSSL_DIST-$(target)): $$(OPENSSL_SSL_LIB-$(target)) $$(OPENSSL_SSL_XCPRIVACY-$(target))
	@echo ">>> Build OpenSSL distribution for $(target)"
	mkdir -p dist

	cd $$(OPENSSL_INSTALL-$(target)) && \
		tar zcvf $(PROJECT_DIR)/$$(OPENSSL_DIST-$(target)) \
			-X $(PROJECT_DIR)/patch/dylib-exclude.txt \
			lib include share

.PHONY: OpenSSL-$(target)
OpenSSL-$(target): $$(OPENSSL_DIST-$(target))

###########################################################################
# Target: mpdecimal
###########################################################################

MPDECIMAL_SRCDIR-$(target)=build/$(os)/$(target)/mpdecimal-$(MPDECIMAL_VERSION)
MPDECIMAL_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/mpdecimal-$(MPDECIMAL_VERSION)
MPDECIMAL_LIB-$(target)=$$(MPDECIMAL_INSTALL-$(target))/lib/libmpdec.a
MPDECIMAL_DIST-$(target)=dist/mpdecimal-$(MPDECIMAL_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(MPDECIMAL_SRCDIR-$(target))/configure: downloads/mpdecimal-$(MPDECIMAL_VERSION).tar.gz
	@echo ">>> Unpack mpdecimal sources for $(target)"
	mkdir -p $$(MPDECIMAL_SRCDIR-$(target))
	tar zxf $$< --strip-components 1 -C $$(MPDECIMAL_SRCDIR-$(target))
	# Patch the source to add support for new platforms
	cd $$(MPDECIMAL_SRCDIR-$(target)) && patch -p1 < $(PROJECT_DIR)/patch/mpdecimal.patch
	# Touch the configure script to ensure that Make identifies it as up to date.
	touch $$(MPDECIMAL_SRCDIR-$(target))/configure

$$(MPDECIMAL_SRCDIR-$(target))/Makefile: $$(MPDECIMAL_SRCDIR-$(target))/configure
	# Configure the build
	cd $$(MPDECIMAL_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		./configure \
			CC="$$(CC-$(target))" \
			CXX="$$(CXX-$(target))" \
			CFLAGS="$$(CFLAGS-$(target))" \
			LDFLAGS="$$(LDFLAGS-$(target))" \
			--disable-shared \
			--enable-static \
			--host=$$(TARGET_TRIPLE-$(target)) \
			--build=$(HOST_ARCH)-apple-darwin \
			--prefix="$$(MPDECIMAL_INSTALL-$(target))" \
			2>&1 | tee -a ../mpdecimal-$(MPDECIMAL_VERSION).config.log

$$(MPDECIMAL_LIB-$(target)): $$(MPDECIMAL_SRCDIR-$(target))/Makefile
	@echo ">>> Build and install mpdecimal for $(target)"
	cd $$(MPDECIMAL_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		make install \
			2>&1 | tee -a ../mpdecimal-$(MPDECIMAL_VERSION).build.log

$$(MPDECIMAL_DIST-$(target)): $$(MPDECIMAL_LIB-$(target))
	@echo ">>> Build MPDECIMAL distribution for $(target)"
	mkdir -p dist

	cd $$(MPDECIMAL_INSTALL-$(target)) && tar zcvf $(PROJECT_DIR)/$$(MPDECIMAL_DIST-$(target)) lib include

.PHONY: mpdecimal-$(target)
mpdecimal-$(target): $$(MPDECIMAL_DIST-$(target))

###########################################################################
# Target: zstd
###########################################################################

ZSTD_SRCDIR-$(target)=build/$(os)/$(target)/zstd-$(ZSTD_VERSION)
ZSTD_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/zstd-$(ZSTD_VERSION)
ZSTD_LIB-$(target)=$$(ZSTD_INSTALL-$(target))/lib/libzstd.a
ZSTD_DIST-$(target)=dist/zstd-$(ZSTD_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(ZSTD_SRCDIR-$(target))/Makefile: downloads/zstd-$(ZSTD_VERSION).tar.gz
	@echo ">>> Unpack zstd sources for $(target)"
	mkdir -p $$(ZSTD_SRCDIR-$(target))
	tar zxf $$< --strip-components 1 -C $$(ZSTD_SRCDIR-$(target))
	# Touch the Makefile script to ensure that Make identifies it as up to date.
	touch $$(ZSTD_SRCDIR-$(target))/Makefile

$$(ZSTD_LIB-$(target)): $$(ZSTD_SRCDIR-$(target))/Makefile
	@echo ">>> Build and install zstd for $(target)"
	cd $$(ZSTD_SRCDIR-$(target)) && \
		PATH="$(PROJECT_DIR)/install/$(os)/bin:$(PATH)" \
		CC="$$(CC-$(target))" \
		AS="$$(AS-$(target))" \
		CFLAGS="$$(CFLAGS-$(target))" \
		LDFLAGS="$$(LDFLAGS-$(target))" \
		make V=1 -C lib install-static install-includes PREFIX=$$(ZSTD_INSTALL-$(target)) \
 			2>&1 | tee -a ../zstd-$(ZSTD_VERSION).build.log

$$(ZSTD_DIST-$(target)): $$(ZSTD_LIB-$(target))
	@echo ">>> Build zstd distribution for $(target)"
	mkdir -p dist

	cd $$(ZSTD_INSTALL-$(target)) && tar zcvf $(PROJECT_DIR)/$$(ZSTD_DIST-$(target)) lib include

.PHONY: zstd-$(target)
zstd-$(target): $$(ZSTD_DIST-$(target))

###########################################################################
# Target: libFFI
###########################################################################

# The configure step is performed as part of the OS-level build.

LIBFFI_SRCDIR-$(os)=build/$(os)/libffi-$(LIBFFI_VERSION)
LIBFFI_SRCDIR-$(target)=$$(LIBFFI_SRCDIR-$(os))/build_$$(ABI-$(target))-$$(ARCH-$(target))
LIBFFI_BUILD_LIB-$(target)=$$(LIBFFI_SRCDIR-$(target))/.libs/libffi.a
LIBFFI_INSTALL-$(target)=$(PROJECT_DIR)/install/$(os)/$(target)/libffi-$(LIBFFI_VERSION)
LIBFFI_LIB-$(target)=$$(LIBFFI_INSTALL-$(target))/lib/libffi.a
LIBFFI_DIST-$(target)=dist/libffi-$(LIBFFI_VERSION)-$(BUILD_NUMBER)-$(target).tar.gz

$$(LIBFFI_BUILD_LIB-$(target)): $$(LIBFFI_SRCDIR-$(os))/darwin_common/include/ffi.h
	@echo ">>> Build libFFI for $(target)"
	cd $$(LIBFFI_SRCDIR-$(target)) && \
		make \
			2>&1 | tee -a ../../libffi-$(LIBFFI_VERSION).build.log

$$(LIBFFI_LIB-$(target)): $$(LIBFFI_BUILD_LIB-$(target))
	@echo ">>> Install libFFI for $(target)"
	mkdir -p $$(LIBFFI_INSTALL-$(target))/lib
	cp $$(LIBFFI_BUILD_LIB-$(target)) $$(LIBFFI_LIB-$(target))

	# Copy the set of platform headers
	cp -f -r $$(LIBFFI_SRCDIR-$(os))/darwin_common/include \
		$$(LIBFFI_INSTALL-$(target))
	cp -f -r $$(LIBFFI_SRCDIR-$(os))/darwin_$$(LIBFFI_HEADER_DIR-$(os))/include/* \
		$$(LIBFFI_INSTALL-$(target))/include

$$(LIBFFI_DIST-$(target)): $$(LIBFFI_LIB-$(target))
	@echo ">>> Build libFFI distribution for $(target)"
	mkdir -p dist

	cd $$(LIBFFI_INSTALL-$(target)) && tar zcvf $(PROJECT_DIR)/$$(LIBFFI_DIST-$(target)) lib include

.PHONY: libFFI-$(target)
libFFI-$(target): $$(LIBFFI_DIST-$(target))

###########################################################################
# Target: Debug
###########################################################################

.PHONY: vars-$(target)
vars-$(target):
	@echo ">>> Environment variables for $(target)"
	@echo "ABI-$(target): $$(ABI-$(target))"
	@echo "SDK-$(target): $$(SDK-$(target))"
	@echo "ARCH-$(target): $$(ARCH-$(target))"
	@echo "TARGET_TRIPLE-$(target): $$(TARGET_TRIPLE-$(target))"
	@echo "SDK_ROOT-$(target): $$(SDK_ROOT-$(target))"
	@echo "CC-$(target): $$(CC-$(target))"
	@echo "AS-$(target): $$(AS-$(target))"
	@echo "CFLAGS-$(target): $$(CFLAGS-$(target))"
	@echo "LDFLAGS-$(target): $$(LDFLAGS-$(target))"
	@echo "BZIP2_SRCDIR-$(target): $$(BZIP2_SRCDIR-$(target))"
	@echo "BZIP2_INSTALL-$(target): $$(BZIP2_INSTALL-$(target))"
	@echo "BZIP2_LIB-$(target): $$(BZIP2_LIB-$(target))"
	@echo "BZIP2_DIST-$(target): $$(BZIP2_DIST-$(target))"
	@echo "XZ_SRCDIR-$(target): $$(XZ_SRCDIR-$(target))"
	@echo "XZ_INSTALL-$(target): $$(XZ_INSTALL-$(target))"
	@echo "XZ_LIB-$(target): $$(XZ_LIB-$(target))"
	@echo "XZ_DIST-$(target): $$(XZ_DIST-$(target))"
	@echo "OPENSSL_SRCDIR-$(target): $$(OPENSSL_SRCDIR-$(target))"
	@echo "OPENSSL_INSTALL-$(target): $$(OPENSSL_INSTALL-$(target))"
	@echo "OPENSSL_SSL_LIB-$(target): $$(OPENSSL_SSL_LIB-$(target))"
	@echo "OPENSSL_DIST-$(target): $$(OPENSSL_DIST-$(target))"
	@echo "MPDECIMAL_SRCDIR-$(target): $$(MPDECIMAL_SRCDIR-$(target))"
	@echo "MPDECIMAL_INSTALL-$(target): $$(MPDECIMAL_INSTALL-$(target))"
	@echo "MPDECIMAL_LIB-$(target): $$(MPDECIMAL_LIB-$(target))"
	@echo "MPDECIMAL_DIST-$(target): $$(MPDECIMAL_DIST-$(target))"
	@echo "LIBFFI_SRCDIR-$(target): $$(LIBFFI_SRCDIR-$(target))"
	@echo "LIBFFI_BUILD_LIB-$(target): $$(LIBFFI_BUILD_LIB-$(target))"
	@echo "LIBFFI_INSTALL-$(target): $$(LIBFFI_INSTALL-$(target))"
	@echo "LIBFFI_LIB-$(target): $$(LIBFFI_LIB-$(target))"
	@echo "LIBFFI_DIST-$(target): $$(LIBFFI_DIST-$(target))"
	@echo

endef # build-target

###########################################################################
# Build for specified sdk (extracted from the base names in $(TARGETS-*))
###########################################################################
#
# Parameters:
# - $1 sdk (e.g., iphoneos, iphonesimulator)
# - $2 OS (e.g., iOS, tvOS)
#
###########################################################################
define build-sdk
sdk=$1
os=$2

SDK_TARGETS-$(sdk)=$$(filter $(sdk).%,$$(TARGETS-$(os)))
SDK_ARCHES-$(sdk)=$$(sort $$(subst .,,$$(suffix $$(SDK_TARGETS-$(sdk)))))

###########################################################################
# SDK: Macro Expansions
###########################################################################

# Expand the build-target macro for target on this OS
$$(foreach target,$$(SDK_TARGETS-$(sdk)),$$(eval $$(call build-target,$$(target),$(os))))

.PHONY: BZip2-$(sdk) XZ-$(sdk) OpenSSL-$(sdk) libFFI-$(sdk)
BZip2-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),BZip2-$$(target))
XZ-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),XZ-$$(target))
OpenSSL-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),OpenSSL-$$(target))
mpdecimal-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),mpdecimal-$$(target))
zstd-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),zstd-$$(target))
libFFI-$(sdk): $$(foreach target,$$(SDK_TARGETS-$(sdk)),libFFI-$$(target))

###########################################################################
# SDK: Debug
###########################################################################

.PHONY: vars-$(sdk)
vars-$(sdk):
	@echo ">>> Environment variables for $(sdk)"
	@echo "SDK_TARGETS-$(sdk): $$(SDK_TARGETS-$(sdk))"
	@echo "SDK_ARCHES-$(sdk): $$(SDK_ARCHES-$(sdk))"
	@echo

endef # build-sdk

###########################################################################
# Build for specified OS (from $(OS_LIST))
###########################################################################
#
# Parameters:
# - $1 - OS (e.g., iOS, tvOS)
#
###########################################################################
define build
os=$1

SDKS-$(os)=$$(sort $$(basename $$(TARGETS-$(os))))

# Expand the build-sdk macro for all the sdks on this OS (e.g., iphoneos, iphonesimulator)
$$(foreach sdk,$$(SDKS-$(os)),$$(eval $$(call build-sdk,$$(sdk),$(os))))

###########################################################################
# Build: libFFI
###########################################################################

$$(LIBFFI_SRCDIR-$(os))/darwin_common/include/ffi.h: downloads/libffi-$(LIBFFI_VERSION).tar.gz
	@echo ">>> Unpack and configure libFFI sources on $(os)"
	mkdir -p $$(LIBFFI_SRCDIR-$(os))
	tar zxf $$< --strip-components 1 -C $$(LIBFFI_SRCDIR-$(os))
	cd $$(LIBFFI_SRCDIR-$(os)) && patch -p1 < $(PROJECT_DIR)/patch/libffi.patch
	# Configure the build
	cd $$(LIBFFI_SRCDIR-$(os)) && \
		python3 generate-darwin-source-and-headers.py --only-$(shell echo $(os) | tr '[:upper:]' '[:lower:]') \
		2>&1 | tee -a ../libffi-$(LIBFFI_VERSION).config.log

###########################################################################
# Build: Macro Expansions
###########################################################################

.PHONY: BZip2-$(os) XZ-$(os) OpenSSL-$(os) libFFI-$(os)
BZip2-$(os): $$(foreach sdk,$$(SDKS-$(os)),BZip2-$$(sdk))
XZ-$(os): $$(foreach sdk,$$(SDKS-$(os)),XZ-$$(sdk))
OpenSSL-$(os): $$(foreach sdk,$$(SDKS-$(os)),OpenSSL-$$(sdk))
mpdecimal-$(os): $$(foreach sdk,$$(SDKS-$(os)),mpdecimal-$$(sdk))
zstd-$(os): $$(foreach sdk,$$(SDKS-$(os)),zstd-$$(sdk))
libFFI-$(os): $$(foreach sdk,$$(SDKS-$(os)),libFFI-$$(sdk))

.PHONY: clean-BZip2-$(os) clean-XZ-$(os) clean-OpenSSL-$(os) clean-mpdecimal-$(os) clean-zstd-$(os) clean-libFFI-$(os)
clean-BZip2-$(os):
	@echo ">>> Clean BZip2 build products on $(os)"
	rm -rf \
		build/$(os)/*/bzip2-$(BZIP2_VERSION) \
		build/$(os)/*/bzip2-$(BZIP2_VERSION).*.log \
		install/$(os)/*/bzip2-$(BZIP2_VERSION) \
		install/$(os)/*/bzip2-$(BZIP2_VERSION).*.log \
		dist/bzip2-$(BZIP2_VERSION)-*

clean-XZ-$(os):
	@echo ">>> Clean XZ build products on $(os)"
	rm -rf \
		build/$(os)/*/xz-$(XZ_VERSION) \
		build/$(os)/*/xz-$(XZ_VERSION).*.log \
		install/$(os)/*/xz-$(XZ_VERSION) \
		install/$(os)/*/xz-$(XZ_VERSION).*.log \
		dist/xz-$(XZ_VERSION)-*

clean-OpenSSL-$(os):
	@echo ">>> Clean OpenSSL build products on $(os)"
	rm -rf \
		build/$(os)/*/openssl-$(OPENSSL_VERSION) \
		build/$(os)/*/openssl-$(OPENSSL_VERSION).*.log \
		install/$(os)/*/openssl-$(OPENSSL_VERSION) \
		install/$(os)/*/openssl-$(OPENSSL_VERSION).*.log \
		dist/openssl-$(OPENSSL_VERSION)-*

clean-mpdecimal-$(os):
	@echo ">>> Clean mpdecimal build products on $(os)"
	rm -rf \
		build/$(os)/*/mpdecimal-$(MPDECIMAL_VERSION) \
		build/$(os)/*/mpdecimal-$(MPDECIMAL_VERSION).*.log \
		install/$(os)/*/mpdecimal-$(MPDECIMAL_VERSION) \
		install/$(os)/*/mpdecimal-$(MPDECIMAL_VERSION).*.log \
		dist/mpdecimal-$(MPDECIMAL_VERSION)-*

clean-zstd-$(os):
	@echo ">>> Clean zstd build products on $(os)"
	rm -rf \
		build/$(os)/*/zstd-$(ZSTD_VERSION) \
		build/$(os)/*/zstd-$(ZSTD_VERSION).*.log \
		install/$(os)/*/zstd-$(ZSTD_VERSION) \
		install/$(os)/*/zstd-$(ZSTD_VERSION).*.log \
		dist/zstd-$(ZSTD_VERSION)-*

clean-libFFI-$(os):
	@echo ">>> Clean libFFI build products on $(os)"
	rm -rf \
		build/$(os)/*/libffi-$(LIBFFI_VERSION) \
		build/$(os)/*/libffi-$(LIBFFI_VERSION).*.log \
		install/$(os)/*/libffi-$(LIBFFI_VERSION) \
		install/$(os)/*/libffi-$(LIBFFI_VERSION).*.log \
		dist/libffi-$(LIBFFI_VERSION)-*

.PHONY: $(os)
$(os): BZip2-$(os) XZ-$(os) OpenSSL-$(os) mpdecimal-$(os) zstd-$(os) libFFI-$(os)

###########################################################################
# Build: Debug
###########################################################################

.PHONY: vars-$(os)
vars-$(os): $$(foreach target,$$(TARGETS-$(os)),vars-$$(target)) $$(foreach sdk,$$(SDKS-$(os)),vars-$$(sdk))
	@echo ">>> Environment variables for $(os)"
	@echo "SDKS-$(os): $$(SDKS-$(os))"
	@echo "LIBFFI_SRCDIR-$(os): $$(LIBFFI_SRCDIR-$(os))"
	@echo

endef # build

# Dump environment variables (for debugging purposes)
.PHONY: vars
vars: $(foreach os,$(OS_LIST),vars-$(os))

# Expand the targets for each product
.PHONY: BZip2 XZ OpenSSL mpdecimal zstd libFFI
BZip2: $(foreach os,$(OS_LIST),BZip2-$(os))
XZ: $(foreach os,$(OS_LIST),XZ-$(os))
OpenSSL: $(foreach os,$(OS_LIST),OpenSSL-$(os))
mpdecimal: $(foreach os,$(OS_LIST),mpdecimal-$(os))
zstd: $(foreach os,$(OS_LIST),zstd-$(os))
libFFI: $(foreach os,$(OS_LIST),libFFI-$(os))

clean-BZip2: $(foreach os,$(OS_LIST),clean-BZip2-$(os))
clean-XZ: $(foreach os,$(OS_LIST),clean-XZ-$(os))
clean-OpenSSL: $(foreach os,$(OS_LIST),clean-OpenSSL-$(os))
clean-mpdecimal: $(foreach os,$(OS_LIST),clean-mpdecimal-$(os))
clean-zstd: $(foreach os,$(OS_LIST),clean-zstd-$(os))
clean-libFFI: $(foreach os,$(OS_LIST),clean-libFFI-$(os))

# Expand the build macro for every OS
$(foreach os,$(OS_LIST),$(eval $(call build,$(os))))
