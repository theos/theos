THEOS ?= $(abspath $(dir $(lastword $(MAKEFILE_LIST)))/..)
include $(THEOS)/makefiles/vercmp.mk

define assert_vercmp
$(if $(filter $(4),$(call __vercmp,$(1),$(2),$(3))),,$(error FAIL: __vercmp($(1), $(2), $(3)) expected '$(4)', got '$(call __vercmp,$(1),$(2),$(3))'))
endef

define assert_vercmp_false
$(if $(call __vercmp,$(1),$(2),$(3)),$(error FAIL: __vercmp($(1), $(2), $(3)) expected empty, got '$(call __vercmp,$(1),$(2),$(3))'),)
endef

# Basic gt / lt / eq
$(call assert_vercmp,1.8,gt,1.7,1)
$(call assert_vercmp_false,1.7,gt,1.8)
$(call assert_vercmp,1.8,eq,1.8,1)
$(call assert_vercmp_false,1.8,eq,1.7)
$(call assert_vercmp,1.8,lt,1.9,1)

# Multi-digit components
$(call assert_vercmp,1.8,lt,1.10,1)
$(call assert_vercmp,1.10,gt,1.8,1)
$(call assert_vercmp,14.5,gt,9.3,1)
$(call assert_vercmp,9.3,lt,14.5,1)

# Differing segment counts and ge / le
$(call assert_vercmp,5.0,eq,5.0.0,1)
$(call assert_vercmp_false,5.0,ge,5.0.1)
$(call assert_vercmp,5.0.1,ge,5.0,1)
$(call assert_vercmp,5.0,ge,5.0,1)
$(call assert_vercmp,5.0,le,5.0.1,1)
$(call assert_vercmp,5.0,le,5.0,1)
$(call assert_vercmp_false,5.0,le,4.9)

.PHONY: test
test:
	@echo "vercmp.mk: OK"
