// File: rnnoise_ladspa.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <ladspa.h>
#include <rnnoise.h>

#define FRAME_SIZE 480 /* 10 ms at 48 kHz */

typedef struct {
    DenoiseState *st_left;
    DenoiseState *st_right;

    LADSPA_Data *in_left;
    LADSPA_Data *in_right;
    LADSPA_Data *out_left;
    LADSPA_Data *out_right;

    float in_buf_l[FRAME_SIZE];
    float out_buf_l[FRAME_SIZE];
    float in_buf_r[FRAME_SIZE];
    float out_buf_r[FRAME_SIZE];
    size_t pos;
} RNNoiseStereoPlugin;

static LADSPA_Handle instantiate(const LADSPA_Descriptor *desc, unsigned long sample_rate) {
    (void)desc;
    if (sample_rate != 48000) {
        return NULL; /* RNNoise model is fixed at 48 kHz */
    }
    RNNoiseStereoPlugin *p = calloc(1, sizeof(RNNoiseStereoPlugin));
    if (!p) return NULL;

    p->st_left = rnnoise_create(NULL);
    p->st_right = rnnoise_create(NULL);
    if (!p->st_left || !p->st_right) {
        if (p->st_left) rnnoise_destroy(p->st_left);
        if (p->st_right) rnnoise_destroy(p->st_right);
        free(p);
        return NULL;
    }
    return p;
}

static void connect_port(LADSPA_Handle instance, unsigned long port, LADSPA_Data *data) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    switch (port) {
        case 0: p->in_left = data; break;
        case 1: p->in_right = data; break;
        case 2: p->out_left = data; break;
        case 3: p->out_right = data; break;
        default: break;
    }
}

static void activate(LADSPA_Handle instance) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    memset(p->in_buf_l, 0, sizeof(p->in_buf_l));
    memset(p->out_buf_l, 0, sizeof(p->out_buf_l));
    memset(p->in_buf_r, 0, sizeof(p->in_buf_r));
    memset(p->out_buf_r, 0, sizeof(p->out_buf_r));
    p->pos = 0;
}

static void run(LADSPA_Handle instance, unsigned long sample_count) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    if (!p->in_left || !p->in_right || !p->out_left || !p->out_right) return;

    for (unsigned long i = 0; i < sample_count; i++) {
        /* Left Channel */
        float out_s_l = p->out_buf_l[p->pos] / 32768.0f;
        p->in_buf_l[p->pos] = p->in_left[i] * 32768.0f;
        p->out_left[i] = out_s_l;

        /* Right Channel */
        float out_s_r = p->out_buf_r[p->pos] / 32768.0f;
        p->in_buf_r[p->pos] = p->in_right[i] * 32768.0f;
        p->out_right[i] = out_s_r;

        p->pos++;
        if (p->pos == FRAME_SIZE) {
            rnnoise_process_frame(p->st_left, p->out_buf_l, p->in_buf_l);
            rnnoise_process_frame(p->st_right, p->out_buf_r, p->in_buf_r);
            p->pos = 0;
        }
    }
}

static void cleanup(LADSPA_Handle instance) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    if (p) {
        if (p->st_left) rnnoise_destroy(p->st_left);
        if (p->st_right) rnnoise_destroy(p->st_right);
        free(p);
    }
}

static const LADSPA_PortDescriptor port_descriptors[4] = {
    LADSPA_PORT_INPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_INPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_OUTPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_OUTPUT | LADSPA_PORT_AUDIO
};

static const char *const port_names[4] = {
    "Input Left",
    "Input Right",
    "Output Left",
    "Output Right"
};

static const LADSPA_PortRangeHint port_hints[4] = {
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f }
};

static const LADSPA_Descriptor descriptor = {
    .UniqueID = 0x524E4E32, /* 'RNN2' */
    .Label = "rnnoise_stereo",
    .Properties = LADSPA_PROPERTY_HARD_RT_CAPABLE,
    .Name = "RNNoise Stereo Suppressor",
    .Maker = "reeloc10",
    .Copyright = "Apache-2.0",
    .PortCount = 4,
    .PortDescriptors = port_descriptors,
    .PortNames = port_names,
    .PortRangeHints = port_hints,
    .ImplementationData = NULL,
    .instantiate = instantiate,
    .connect_port = connect_port,
    .activate = activate,
    .run = run,
    .run_adding = NULL,
    .set_run_adding_gain = NULL,
    .deactivate = NULL,
    .cleanup = cleanup
};

__attribute__((visibility("default")))
const LADSPA_Descriptor *ladspa_descriptor(unsigned long index) {
    return (index == 0) ? &descriptor : NULL;
}
