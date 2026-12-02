package mobilelink

import "strings"

// DeviceInfo is descriptive metadata. Device trust continues to use the pinned key.
type DeviceInfo struct {
	Platform string `json:"platform"`
	Model    string `json:"model"`
}

// iOS exposes a hardware identifier rather than the retail model name.
// Identifier reference: https://github.com/devicekit/DeviceKit/blob/master/Source/Device.generated.swift
var iphoneModels = map[string]string{
	"iPhone11,2": "iPhone XS", "iPhone11,4": "iPhone XS Max", "iPhone11,6": "iPhone XS Max", "iPhone11,8": "iPhone XR",
	"iPhone12,1": "iPhone 11", "iPhone12,3": "iPhone 11 Pro", "iPhone12,5": "iPhone 11 Pro Max", "iPhone12,8": "iPhone SE (第 2 代)",
	"iPhone13,1": "iPhone 12 mini", "iPhone13,2": "iPhone 12", "iPhone13,3": "iPhone 12 Pro", "iPhone13,4": "iPhone 12 Pro Max",
	"iPhone14,2": "iPhone 13 Pro", "iPhone14,3": "iPhone 13 Pro Max", "iPhone14,4": "iPhone 13 mini", "iPhone14,5": "iPhone 13", "iPhone14,6": "iPhone SE (第 3 代)",
	"iPhone14,7": "iPhone 14", "iPhone14,8": "iPhone 14 Plus", "iPhone15,2": "iPhone 14 Pro", "iPhone15,3": "iPhone 14 Pro Max",
	"iPhone15,4": "iPhone 15", "iPhone15,5": "iPhone 15 Plus", "iPhone16,1": "iPhone 15 Pro", "iPhone16,2": "iPhone 15 Pro Max",
	"iPhone17,1": "iPhone 16 Pro", "iPhone17,2": "iPhone 16 Pro Max", "iPhone17,3": "iPhone 16", "iPhone17,4": "iPhone 16 Plus", "iPhone17,5": "iPhone 16e",
	"iPhone18,1": "iPhone 17 Pro", "iPhone18,2": "iPhone 17 Pro Max", "iPhone18,3": "iPhone 17", "iPhone18,4": "iPhone Air", "iPhone18,5": "iPhone 17e",
}

var ipadModels = map[string]string{
	"iPad13,1": "iPad Air (第 4 代)", "iPad13,2": "iPad Air (第 4 代)",
	"iPad13,4": "iPad Pro 11 英寸 (第 3 代)", "iPad13,5": "iPad Pro 11 英寸 (第 3 代)", "iPad13,6": "iPad Pro 11 英寸 (第 3 代)", "iPad13,7": "iPad Pro 11 英寸 (第 3 代)",
	"iPad13,8": "iPad Pro 12.9 英寸 (第 5 代)", "iPad13,9": "iPad Pro 12.9 英寸 (第 5 代)", "iPad13,10": "iPad Pro 12.9 英寸 (第 5 代)", "iPad13,11": "iPad Pro 12.9 英寸 (第 5 代)",
	"iPad13,16": "iPad Air (第 5 代)", "iPad13,17": "iPad Air (第 5 代)",
	"iPad13,18": "iPad (第 10 代)", "iPad13,19": "iPad (第 10 代)",
	"iPad14,1": "iPad mini (第 6 代)", "iPad14,2": "iPad mini (第 6 代)",
	"iPad14,3": "iPad Pro 11 英寸 (第 4 代)", "iPad14,4": "iPad Pro 11 英寸 (第 4 代)",
	"iPad14,5": "iPad Pro 12.9 英寸 (第 6 代)", "iPad14,6": "iPad Pro 12.9 英寸 (第 6 代)",
	"iPad14,8": "iPad Air 11 英寸 (M2)", "iPad14,9": "iPad Air 11 英寸 (M2)",
	"iPad14,10": "iPad Air 13 英寸 (M2)", "iPad14,11": "iPad Air 13 英寸 (M2)",
	"iPad15,3": "iPad Air 11 英寸 (M3)", "iPad15,4": "iPad Air 11 英寸 (M3)",
	"iPad15,5": "iPad Air 13 英寸 (M3)", "iPad15,6": "iPad Air 13 英寸 (M3)",
	"iPad15,7": "iPad (A16)", "iPad15,8": "iPad (A16)",
	"iPad16,1": "iPad mini (A17 Pro)", "iPad16,2": "iPad mini (A17 Pro)",
	"iPad16,3": "iPad Pro 11 英寸 (M4)", "iPad16,4": "iPad Pro 11 英寸 (M4)",
	"iPad16,5": "iPad Pro 13 英寸 (M4)", "iPad16,6": "iPad Pro 13 英寸 (M4)",
}

func DeviceModel(platform, model string) string {
	model = strings.TrimSpace(model)
	if platform == "ios" {
		if name := iphoneModels[model]; name != "" {
			return name
		}
		if name := ipadModels[model]; name != "" {
			return name
		}
		if strings.HasPrefix(model, "iPhone") {
			return "iPhone (" + model + ")"
		}
		if strings.HasPrefix(model, "iPad") {
			return "iPad (" + model + ")"
		}
	}
	return model
}
