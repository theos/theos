# We have to figure out the target version here, as we need it in the calculation of the deployment version.
_TARGET_VERSION_GE_13_0 = $(call __simplify,_TARGET_VERSION_GE_13_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,13.0))
_TARGET_VERSION_GE_12_1 = $(call __simplify,_TARGET_VERSION_GE_12_1,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,12.1))
_TARGET_VERSION_GE_12_0 = $(call __simplify,_TARGET_VERSION_GE_12_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,12.0))
_TARGET_VERSION_GE_11_0 = $(call __simplify,_TARGET_VERSION_GE_11_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,11.0))
_TARGET_VERSION_GE_10_0 = $(call __simplify,_TARGET_VERSION_GE_10_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,10.0))
_TARGET_VERSION_GE_8_4 = $(call __simplify,_TARGET_VERSION_GE_8_4,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,8.4))
_TARGET_VERSION_GE_7_0 = $(call __simplify,_TARGET_VERSION_GE_7_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,7.0))
_TARGET_VERSION_GE_6_0 = $(call __simplify,_TARGET_VERSION_GE_6_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,6.0))
_TARGET_VERSION_GE_4_0 = $(call __simplify,_TARGET_VERSION_GE_4_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,4.0))
_TARGET_VERSION_GE_3_0 = $(call __simplify,_TARGET_VERSION_GE_3_0,$(call __vercmp,$(_THEOS_TARGET_SDK_VERSION),ge,3.0))

ifeq ($(_TARGET_VERSION_GE_13_0),1)
	_THEOS_TARGET_USE_CLANG_TARGET_FLAG := $(_THEOS_TRUE)
endif

ifeq ($(_TARGET_VERSION_GE_12_0),1)
	_TARGET_LIBCPP_CCFLAGS := -stdlib=libc++
	_TARGET_LIBCPP_LDFLAGS := -stdlib=libc++
endif

ifeq ($(_TARGET_VERSION_GE_12_0),1)
	_THEOS_TARGET_DEFAULT_OS_DEPLOYMENT_VERSION := 9.0
else ifeq ($(_TARGET_VERSION_GE_10_0),1)
	_THEOS_TARGET_DEFAULT_OS_DEPLOYMENT_VERSION := 6.0
else ifeq ($(_TARGET_VERSION_GE_7_0),1)
	_THEOS_TARGET_DEFAULT_OS_DEPLOYMENT_VERSION := 5.0
else ifeq ($(_TARGET_VERSION_GE_6_0),1)
	_THEOS_TARGET_DEFAULT_OS_DEPLOYMENT_VERSION := 4.3
else
	_THEOS_TARGET_DEFAULT_OS_DEPLOYMENT_VERSION := 3.0
endif

_THEOS_DARWIN_STABLE_SWIFT_VERSION := 12.2

_DEPLOY_VERSION_GE_15_4 = $(call __simplify,_DEPLOY_VERSION_GE_15_4,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,15.4))
_DEPLOY_VERSION_GE_14_0 = $(call __simplify,_DEPLOY_VERSION_GE_14_0,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,14.0))
_DEPLOY_VERSION_GE_11_0 = $(call __simplify,_DEPLOY_VERSION_GE_11_0,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,11.0))
_DEPLOY_VERSION_GE_9_0 = $(call __simplify,_DEPLOY_VERSION_GE_9_0,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,9.0))
_DEPLOY_VERSION_GE_5_0 = $(call __simplify,_DEPLOY_VERSION_GE_5_0,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,5.0))
_DEPLOY_VERSION_GE_3_0 = $(call __simplify,_DEPLOY_VERSION_GE_3_0,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),ge,3.0))
_DEPLOY_VERSION_LT_4_3 = $(call __simplify,_DEPLOY_VERSION_LT_4_3,$(call __vercmp,$(_THEOS_TARGET_OS_DEPLOYMENT_VERSION),lt,4.3))

ifeq ($(_TARGET_VERSION_GE_6_0)$(_DEPLOY_VERSION_GE_3_0)$(_DEPLOY_VERSION_LT_4_3),111)
ifeq ($(ARCHS)$(IPHONE_ARCHS)$(_THEOS_TARGET_WARNED_DEPLOY),)
before-all::
	@$(PRINT_FORMAT_WARNING) "Deploying to iOS 3.0 while building for 6.0 will generate armv7-only binaries." >&2
export _THEOS_TARGET_WARNED_DEPLOY := 1
endif
endif

ifeq ($(_DEPLOY_VERSION_GE_11_0),1) # } Deploy >= 11.0 {
ifeq ($(_TARGET_VERSION_GE_12_1),1) # >= 12.1 {
	ARCHS ?= arm64 arm64e
else # } else {
	ARCHS ?= arm64
endif # }
else ifeq ($(_TARGET_VERSION_GE_7_0),1) # } >= 7.0 {
ifeq ($(_TARGET_VERSION_GE_12_1),1) # >= 12.1 {
	ARCHS ?= armv7 arm64 arm64e
else # } else {
	ARCHS ?= armv7 arm64
endif # }
else ifeq ($(_TARGET_VERSION_GE_6_0),1) # } >= 6.0 {
ifeq ($(_TARGET_VERSION_GE_7_0)$(_DEPLOY_VERSION_GE_5_0),11) # >= 7.0, Deploy >= 5.0 {
	ARCHS ?= armv7 arm64
else # } else {
	ARCHS ?= armv7
endif # }
else ifeq ($(_TARGET_VERSION_GE_3_0),1) # } >= 3.0 {
	ARCHS ?= armv6 armv7
else # } < 3.0 {
	ARCHS ?= armv6
endif # }

ifeq ($(_TARGET_VERSION_GE_11_0),1)
	NEUTRAL_ARCH := arm64
else
	NEUTRAL_ARCH := armv7
endif

ifeq ($(_TARGET_VERSION_GE_8_4),1)
	_THEOS_DARWIN_CAN_USE_MODULES := $(_THEOS_TRUE)
endif

# “iOS 9 changed the 32-bit pagesize on 64-bit CPUs from 4096 bytes to 16384: all 32-bit binaries
# must now be compiled with -Wl,-segalign,4000.” https://twitter.com/saurik/status/654198997024796672
ifneq ($(filter armv6 armv7 armv7s,$(THEOS_CURRENT_ARCH)),)
	LEGACYFLAGS := -Xlinker -segalign -Xlinker 4000
endif

# Warn about using clang >=12.0.0 when deploying for arm64e before iOS 14.0, which uses an old ABI
# not supported by newer clang releases.
ifneq ($(_DEPLOY_VERSION_GE_14_0),1)
ifneq ($(filter arm64e,$(ARCHS)),)
_TARGET_CC_VERSION_GE_1200 := $(call __vercmp,$(_THEOS_TARGET_CC_VERSION),ge,12.0.0)
ifeq ($(_TARGET_CC_VERSION_GE_1200),1)
before-all::
	@$(PRINT_FORMAT_WARNING) "Building for iOS $(_THEOS_TARGET_OS_DEPLOYMENT_VERSION), but the current toolchain can’t produce arm64e binaries for iOS earlier than 14.0. More information: https://theos.dev/docs/arm64e-deployment" >&2
endif
endif
endif

# Warn about building for 32-bit architectures with Xcode 27+ (ld without ld-classic),
# which drops armv6 link support and emits armv7/armv7s binaries without classic lazy binding.
ifneq ($(THEOS_CURRENT_INSTANCE),)
ifeq ($(THEOS_CURRENT_ARCH),)
_THEOS_TARGET_32BIT_ARCHS = $(filter armv6 armv7 armv7s,$(TARGET_ARCHS))
_THEOS_TARGET_LD_VERSION_OUTPUT = $(shell $(TARGET_LD) $(if $(_THEOS_TARGET_SDK_BIN_PREFIX),-fuse-ld=$(SDKBINPATH)/$(_THEOS_TARGET_SDK_BIN_PREFIX)ld) -Wl,-v 2>&1)

before-$(THEOS_CURRENT_INSTANCE)-all::
	$(if $(_THEOS_TARGET_32BIT_ARCHS),$(if $(findstring PROJECT:ld-,$(_THEOS_TARGET_LD_VERSION_OUTPUT)),$(if $(findstring will use ld-classic,$(_THEOS_TARGET_LD_VERSION_OUTPUT)),,@$(PRINT_FORMAT_WARNING) "Building $(THEOS_CURRENT_INSTANCE) for 32-bit architectures ($(_THEOS_TARGET_32BIT_ARCHS)), but the current toolchain lacks ld-classic (Xcode 27+). Binaries may fail to link or crash on older iOS versions. More information: https://theos.dev/docs/32-bit-deployment" >&2)))
endif
endif

# Use of __DATA_CONST causes broken binaries on iOS < 9.
ifeq ($(_TARGET_VERSION_GE_10_0),1)
ifeq ($(_DEPLOY_VERSION_GE_9_0),)
LEGACYFLAGS := $(LEGACYFLAGS) -Xlinker -no_data_const
endif
endif

# ObjC class_ro pointer authentication was introduced in iOS 15.4 (Xcode 13.3 / Apple Clang 13.1.6).
# Explicitly disable it when deploying to earlier iOS versions on arm64e.
ifeq ($(THEOS_PLATFORM_NAME)-$(THEOS_CURRENT_ARCH),macosx-arm64e)
ifneq ($(_DEPLOY_VERSION_GE_15_4),1)
_TARGET_CC_VERSION_GE_1316 := $(call __vercmp,$(_THEOS_TARGET_CC_VERSION),ge,13.1.6)
ifeq ($(_TARGET_CC_VERSION_GE_1316),1)
	_THEOS_TARGET_CC_CFLAGS += -fno-ptrauth-objc-class-ro
endif
endif
endif
