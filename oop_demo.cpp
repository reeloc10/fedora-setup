// File: oop_demo.cpp
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <iostream>
#include <memory>
#include <string>
#include <utility>

class Device {
public:
    explicit Device(std::string name) : name_(std::move(name)) {}
    virtual ~Device() = default;

    const std::string& name() const noexcept { return name_; }
    virtual void describe() const {
        std::cout << "Device: " << name_ << '\n';
    }

private:
    std::string name_;
};

class AudioNode final : public Device {
public:
    AudioNode(std::string name, int channels)
        : Device(std::move(name)), channels_(channels) {}

    void describe() const override {
        std::cout << "AudioNode: " << name()
                  << " (" << channels_ << " ch)\n";
    }

    int channels() const noexcept { return channels_; }

private:
    int channels_;
};

int main() {
    std::unique_ptr<Device> dev = std::make_unique<AudioNode>("synth-bus", 2);
    dev->describe();

    AudioNode node("limiter", 1);
    std::cout << "Channels: " << node.channels() << '\n';
    return 0;
}
