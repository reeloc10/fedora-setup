// File: speex_lv2.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <lv2/core/lv2.h>
#include <speex/speex_preprocess.h>

#define FRAME_SIZE 480 /* 10 ms at 48 kHz */
#define DEFAULT_SUPPRESSION -30.0f

#define SAMPLE_RATE_TARGET      48000
#define SAMPLE_RATE_BOUND_LOW   47990.0
#define SAMPLE_RATE_BOUND_HIGH  48010.0

#define FRAME_DATA_TYPE int16_t

#define SPEEX_URI "http://github.com/reeloc10/speex_stereo_suppressor"

#define PORT_INPUT_L       0
#define PORT_INPUT_R       1
#define PORT_OUTPUT_L      2
#define PORT_OUTPUT_R      3
#define PORT_ATTENUATION   4

typedef struct {
    SpeexPreprocessState *st_left;
    SpeexPreprocessState *st_right;

    const float *in_left;
    const float *in_right;
    float *out_left;
    float *out_right;
    const float *attenuation;

    FRAME_DATA_TYPE in_buf_l[FRAME_SIZE];
    FRAME_DATA_TYPE out_buf_l[FRAME_SIZE];
    FRAME_DATA_TYPE in_buf_r[FRAME_SIZE];
    FRAME_DATA_TYPE out_buf_r[FRAME_SIZE];
    size_t pos;
} SpeexStereoPlugin;

static LV2_Handle instantiate(const LV2_Descriptor *desc, double sample_rate, const char *bundle_path, const LV2_Feature *const *features) {
    (void)desc;
    (void)bundle_path;
    (void)features;
    fprintf(stderr, "[Speex Debug] instantiate called with sample_rate = %f\n", sample_rate);
    if (sample_rate < SAMPLE_RATE_BOUND_LOW || sample_rate > SAMPLE_RATE_BOUND_HIGH) {
        fprintf(stderr, "[Speex Plugin Error] Unsupported sample rate: %f Hz (Speex model requires exactly 48000 Hz)\n", sample_rate);
        return NULL;
    }
    SpeexStereoPlugin *p = calloc(1, sizeof(SpeexStereoPlugin));
    if (!p) {
        fprintf(stderr, "[Speex Plugin Error] Failed to allocate memory for plugin instance\n");
        return NULL;
    }

    p->st_left = speex_preprocess_state_init(FRAME_SIZE, SAMPLE_RATE_TARGET);
    p->st_right = speex_preprocess_state_init(FRAME_SIZE, SAMPLE_RATE_TARGET);
    if (!p->st_left || !p->st_right) {
        fprintf(stderr, "[Speex Plugin Error] Failed to initialize Speex preprocess states\n");
        if (p->st_left) speex_preprocess_state_destroy(p->st_left);
        if (p->st_right) speex_preprocess_state_destroy(p->st_right);
        free(p);
        return NULL;
    }

    int denoise = 1;
    int noise_suppress = -30;
    int vad = 0; /* Voice detection for gate disabled */

    speex_preprocess_ctl(p->st_left, SPEEX_PREPROCESS_SET_DENOISE, &denoise);
    speex_preprocess_ctl(p->st_left, SPEEX_PREPROCESS_SET_NOISE_SUPPRESS, &noise_suppress);
    speex_preprocess_ctl(p->st_left, SPEEX_PREPROCESS_SET_VAD, &vad);

    speex_preprocess_ctl(p->st_right, SPEEX_PREPROCESS_SET_DENOISE, &denoise);
    speex_preprocess_ctl(p->st_right, SPEEX_PREPROCESS_SET_NOISE_SUPPRESS, &noise_suppress);
    speex_preprocess_ctl(p->st_right, SPEEX_PREPROCESS_SET_VAD, &vad);

    return (LV2_Handle)p;
}

static void connect_port(LV2_Handle instance, uint32_t port, void *data) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    switch (port) {
        case PORT_INPUT_L:     p->in_left = (const float *)data; break;
        case PORT_INPUT_R:     p->in_right = (const float *)data; break;
        case PORT_OUTPUT_L:    p->out_left = (float *)data; break;
        case PORT_OUTPUT_R:    p->out_right = (float *)data; break;
        case PORT_ATTENUATION: p->attenuation = (const float *)data; break;
        default: break;
    }
}

static void activate(LV2_Handle instance) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    fprintf(stderr, "[Speex Debug] activate called\n");
    memset(p->in_buf_l, 0, sizeof(p->in_buf_l));
    memset(p->out_buf_l, 0, sizeof(p->out_buf_l));
    memset(p->in_buf_r, 0, sizeof(p->in_buf_r));
    memset(p->out_buf_r, 0, sizeof(p->out_buf_r));
    p->pos = 0;
}

static void run(LV2_Handle instance, uint32_t sample_count) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;

    if (!p->in_left || !p->in_right || !p->out_left || !p->out_right) {
        fprintf(stderr, "[Speex Debug] run skipped: ports not fully connected (in_l=%p, in_r=%p, out_l=%p, out_r=%p)\n",
                (void*)p->in_left, (void*)p->in_right, (void*)p->out_left, (void*)p->out_right);
        return;
    }

    if (p->attenuation) {
        int ns = (int)*(p->attenuation);
        speex_preprocess_ctl(p->st_left, SPEEX_PREPROCESS_SET_NOISE_SUPPRESS, &ns);
        speex_preprocess_ctl(p->st_right, SPEEX_PREPROCESS_SET_NOISE_SUPPRESS, &ns);
    }

    for (uint32_t i = 0; i < sample_count; i++) {
        /* 1. Capture incoming sample into input accumulator */
        p->in_buf_l[p->pos] = (FRAME_DATA_TYPE)(p->in_left[i] * 32768.0f);
        p->in_buf_r[p->pos] = (FRAME_DATA_TYPE)(p->in_right[i] * 32768.0f);

        /* 2. Output the previously processed sample from our output buffer */
        p->out_left[i] = (float)p->out_buf_l[p->pos] / 32768.0f;
        p->out_right[i] = (float)p->out_buf_r[p->pos] / 32768.0f;

        /* 3. Advance position and process frame when full */
        p->pos++;
        if (p->pos == FRAME_SIZE) {
            /* Copy input buffer over to output buffer so Speex can process in-place */
            memcpy(p->out_buf_l, p->in_buf_l, sizeof(p->in_buf_l));
            memcpy(p->out_buf_r, p->in_buf_r, sizeof(p->in_buf_r));

            speex_preprocess_run(p->st_left, p->out_buf_l);
            speex_preprocess_run(p->st_right, p->out_buf_r);

            p->pos = 0;
        }
    }
}

static void cleanup(LV2_Handle instance) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    fprintf(stderr, "[Speex Debug] cleanup called\n");
    if (p) {
        if (p->st_left) speex_preprocess_state_destroy(p->st_left);
        if (p->st_right) speex_preprocess_state_destroy(p->st_right);
        free(p);
    }
}

static const LV2_Descriptor descriptor = {
    .URI             = SPEEX_URI,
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
