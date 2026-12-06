// File: rnnoise_lv2.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <lv2/core/lv2.h>
#include <rnnoise.h>

#define FRAME_SIZE 480 /* 10 ms at 48 kHz */

#define SAMPLE_RATE_BOUND_LOW   47990.0
#define SAMPLE_RATE_BOUND_HIGH  48010.0

#define FRAME_DATA_TYPE float

#define RNNOISE_URI "http://github.com/reeloc10/rnnoise_stereo"

typedef struct {
    DenoiseState *st_left;
    DenoiseState *st_right;

    float *in_left;
    float *in_right;
    float *out_left;
    float *out_right;

    FRAME_DATA_TYPE in_buf_l[FRAME_SIZE];
    FRAME_DATA_TYPE out_buf_l[FRAME_SIZE];
    FRAME_DATA_TYPE in_buf_r[FRAME_SIZE];
    FRAME_DATA_TYPE out_buf_r[FRAME_SIZE];
    size_t pos;
} RNNoiseStereoPlugin;

static LV2_Handle instantiate(const LV2_Descriptor *desc, double sample_rate, const char *bundle_path, const LV2_Feature *const *features) {
    (void)desc;
    (void)bundle_path;
    (void)features;
    if (sample_rate < SAMPLE_RATE_BOUND_LOW || sample_rate > SAMPLE_RATE_BOUND_HIGH) {
        fprintf(stderr, "[RNNoise Plugin Error] Unsupported sample rate: %f Hz (Speex model requires exactly 48000 Hz)\n", sample_rate);
        return NULL; /* RNNoise model is fixed at 48 kHz */
    }
    RNNoiseStereoPlugin *p = calloc(1, sizeof(RNNoiseStereoPlugin));
    if (!p) {
        fprintf(stderr, "[RNNoise Plugin Error] struct allocation failed\n");
        return NULL;
    }

    p->st_left = rnnoise_create(NULL);
    p->st_right = rnnoise_create(NULL);
    if (!p->st_left || !p->st_right) {
        fprintf(stderr, "[RNNoise Plugin Error] buffers allocation failed\n");
        if (p->st_left) rnnoise_destroy(p->st_left);
        if (p->st_right) rnnoise_destroy(p->st_right);
        free(p);
        return NULL;
    }
    return (LV2_Handle)p;
}

static void connect_port(LV2_Handle instance, uint32_t port, void *data) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    switch (port) {
        case 0: p->in_left = (float *)data; break;
        case 1: p->in_right = (float *)data; break;
        case 2: p->out_left = (float *)data; break;
        case 3: p->out_right = (float *)data; break;
        default: break;
    }
}

static void activate(LV2_Handle instance) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    memset(p->in_buf_l, 0, sizeof(p->in_buf_l));
    memset(p->out_buf_l, 0, sizeof(p->out_buf_l));
    memset(p->in_buf_r, 0, sizeof(p->in_buf_r));
    memset(p->out_buf_r, 0, sizeof(p->out_buf_r));
    p->pos = 0;
}

static void run(LV2_Handle instance, uint32_t sample_count) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    if (!p->in_left || !p->in_right || !p->out_left || !p->out_right) return;

    for (uint32_t i = 0; i < sample_count; i++) {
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

static void cleanup(LV2_Handle instance) {
    RNNoiseStereoPlugin *p = (RNNoiseStereoPlugin *)instance;
    if (p) {
        if (p->st_left) rnnoise_destroy(p->st_left);
        if (p->st_right) rnnoise_destroy(p->st_right);
        free(p);
    }
}

static const LV2_Descriptor descriptor = {
    .URI             = RNNOISE_URI,
    .instantiate     = instantiate,
    .connect_port    = connect_port,
    .activate        = activate,
    .run             = run,
    .deactivate      = NULL,
    .cleanup         = cleanup,
    .extension_data  = NULL
};

__attribute__((visibility("default")))
const LV2_Descriptor *lv2_descriptor(uint32_t index) {
    return (index == 0) ? &descriptor : NULL;
}
