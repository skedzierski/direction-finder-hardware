#include "direction_finder.h"
#include "xparameters.h"
#include "xaxidma.h"
#include "xuartps.h"
#include <xaxidma_hw.h>
#include <xil_types.h>
#include <xstatus.h>
#include <xuartps_hw.h>
#include "xil_cache.h"
#include "sleep.h"

extern XAxiDma_Config* dma_config;
extern XAxiDma dma_inst;

extern XUartPs_Config *uart_config;
extern XUartPs Uart_PS;

static bool ch_has_data[4] = {0};

//extern uint8_t samples[4][TRANSFORM_SIZE*SAMPLE_SIZE];
//extern uint8_t spectrum[4][TRANSFORM_SIZE*SAMPLE_SIZE];

extern uint8_t samples[TRANSFORM_SIZE*SAMPLE_SIZE];
extern uint8_t spectrum[TRANSFORM_SIZE*SAMPLE_SIZE];

#define MAX_PKT_LEN TRANSFORM_SIZE*SAMPLE_SIZE
//#define MAX_PKT_LEN 10
#define POLL_TIMEOUT_COUNTER 1000000U

int TimeOut = POLL_TIMEOUT_COUNTER;

void fetch_samples(uint8_t* samples, int ch_id, size_t ch_size)
{
    while(!XUartPs_IsReceiveData(XPAR_UART1_BASEADDR));
    if(XUartPs_IsReceiveData(XPAR_UART1_BASEADDR))
    {
        XUartPs_Recv(&Uart_PS, samples, ch_size);
    }
    ch_has_data[ch_id] = true;
}

bool all_ch_have_data()
{
    for(int i = 0; i < 4; i++)
    {
        if(!ch_has_data[i])
            return false;
    }
    return true;
}

void send_spectrum(uint8_t** spectrum, int ch_id, size_t ch_size)
{
    while(!XUartPs_IsTransmitEmpty(&Uart_PS));
    XUartPs_Send(&Uart_PS, spectrum[ch_id], ch_size);
}

void compute_fft(void)
{
    /* Flush the buffers before the DMA transfer, in case the Data Cache
	 * is enabled
	 */
	Xil_DCacheFlushRange((UINTPTR)samples, MAX_PKT_LEN);
	Xil_DCacheFlushRange((UINTPTR)spectrum, MAX_PKT_LEN);
    int status = 0;
    
    status = XAxiDma_SimpleTransfer(&dma_inst, (UINTPTR)spectrum, MAX_PKT_LEN, XAXIDMA_DEVICE_TO_DMA);
    if(status != XST_SUCCESS)
        xil_printf("DMA transfer from device failed\r\n");

    status = XAxiDma_SimpleTransfer(&dma_inst, (UINTPTR)samples,MAX_PKT_LEN, XAXIDMA_DMA_TO_DEVICE);
    if(status != XST_SUCCESS)
    {
        xil_printf("DMA transfer to device failed\r\n");
    }

    while (TimeOut) {
        if (!(XAxiDma_Busy(&dma_inst, XAXIDMA_DEVICE_TO_DMA)) &&
            !(XAxiDma_Busy(&dma_inst, XAXIDMA_DMA_TO_DEVICE))) {
            break;
        }
        TimeOut--;
        usleep(1U);
    }
}

int get_ch_id(const char* cmd)
{
    unsigned char id_as_char = cmd[3];
    return id_as_char - '0';    
}
