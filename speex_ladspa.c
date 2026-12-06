// File: speex_ladspa.c
// SPDX-License-Identifier: Apache-2.0
// Copyright 2026 reeloc10

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <stdio.h>
#include <ladspa.h>
#include <speex/speex_preprocess.h>

#define FRAME_SIZE 480 /* 10 ms at 48 kHz */
#define DEFAULT_SUPPRESSION -30.0f

#define PORT_INPUT_L       0
#define PORT_INPUT_R       1
#define PORT_OUTPUT_L      2
#define PORT_OUTPUT_R      3
#define PORT_ATTENUATION   4

typedef struct {
    SpeexPreprocessState *st_left;
    SpeexPreprocessState *st_right;

    const LADSPA_Data *in_left;
    const LADSPA_Data *in_right;
    LADSPA_Data *out_left;
    LADSPA_Data *out_right;
    const LADSPA_Data *attenuation;

    int16_t in_buf_l[FRAME_SIZE];
    int16_t out_buf_l[FRAME_SIZE];
    int16_t in_buf_r[FRAME_SIZE];
    int16_t out_buf_r[FRAME_SIZE];
    size_t pos;
} SpeexStereoPlugin;

static LADSPA_Handle instantiate(const LADSPA_Descriptor *desc, unsigned long sample_rate) {
    (void)desc;
    fprintf(stderr, "[Speex Debug] instantiate called with sample_rate = %lu\n", sample_rate);
    if (sample_rate != 48000) {
        fprintf(stderr, "[Speex Plugin Error] Unsupported sample rate: %lu Hz (Speex model requires exactly 48000 Hz)\n", sample_rate);
        return NULL;
    }
    SpeexStereoPlugin *p = calloc(1, sizeof(SpeexStereoPlugin));
    if (!p) {
        fprintf(stderr, "[Speex Plugin Error] Failed to allocate memory for plugin instance\n");
        return NULL;
    }

    p->st_left = speex_preprocess_state_init(FRAME_SIZE, sample_rate);
    p->st_right = speex_preprocess_state_init(FRAME_SIZE, sample_rate);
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

    return p;
}

static void connect_port(LADSPA_Handle instance, unsigned long port, LADSPA_Data *data) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    switch (port) {
        case PORT_INPUT_L:     p->in_left = data; break;
        case PORT_INPUT_R:     p->in_right = data; break;
        case PORT_OUTPUT_L:    p->out_left = data; break;
        case PORT_OUTPUT_R:    p->out_right = data; break;
        case PORT_ATTENUATION: p->attenuation = data; break;
        default: break;
    }
}

static void activate(LADSPA_Handle instance) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    fprintf(stderr, "[Speex Debug] activate called\n");
    memset(p->in_buf_l, 0, sizeof(p->in_buf_l));
    memset(p->out_buf_l, 0, sizeof(p->out_buf_l));
    memset(p->in_buf_r, 0, sizeof(p->in_buf_r));
    memset(p->out_buf_r, 0, sizeof(p->out_buf_r));
    p->pos = 0;
}

static void run(LADSPA_Handle instance, unsigned long sample_count) {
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

    for (unsigned long i = 0; i < sample_count; i++) {
        /* 1. Capture incoming sample into input accumulator */
        p->in_buf_l[p->pos] = (int16_t)(p->in_left[i] * 32768.0f);
        p->in_buf_r[p->pos] = (int16_t)(p->in_right[i] * 32768.0f);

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

static void cleanup(LADSPA_Handle instance) {
    SpeexStereoPlugin *p = (SpeexStereoPlugin *)instance;
    fprintf(stderr, "[Speex Debug] cleanup called\n");
    if (p) {
        if (p->st_left) speex_preprocess_state_destroy(p->st_left);
        if (p->st_right) speex_preprocess_state_destroy(p->st_right);
        free(p);
    }
}

static const LADSPA_PortDescriptor port_descriptors[5] = {
    LADSPA_PORT_INPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_INPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_OUTPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_OUTPUT | LADSPA_PORT_AUDIO,
    LADSPA_PORT_INPUT | LADSPA_PORT_CONTROL
};

static const char *const port_names[5] = {
    "Input Left",
    "Input Right",
    "Output Left",
    "Output Right",
    "Noise Suppression (dB)"
};

static const LADSPA_PortRangeHint port_hints[5] = {
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f },
    { 0, 0.0f, 0.0f },
    { LADSPA_HINT_BOUNDED_BELOW | LADSPA_HINT_BOUNDED_ABOVE, DEFAULT_SUPPRESSION, 0.0f }
};

static const LADSPA_Descriptor descriptor = {
    .UniqueID = 0x53505832, /* 'SPX2' */
    .Label = "speex_stereo_suppressor",
    .Properties = LADSPA_PROPERTY_HARD_RT_CAPABLE,
    .Name = "Speex Stereo Noise Suppressor",
    .Maker = "reeloc10",
    .Copyright = "Apache-2.0",
    .PortCount = 5,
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
