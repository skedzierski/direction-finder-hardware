#pragma once

#include "stdint.h"
#include "stdbool.h"
#include "stddef.h"

#define TRANSFORM_SIZE 4096
#define SAMPLE_SIZE 4

void fetch_samples(uint8_t* samples, int ch_id, size_t ch_size);
int get_ch_id(const char* cmd);
void send_spectrum(uint8_t** spectrum, int ch_id, size_t ch_size);
bool all_ch_have_data(void);
void compute_fft(void);