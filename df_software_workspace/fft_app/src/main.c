/******************************************************************************
* Copyright (C) 2023 Advanced Micro Devices, Inc. All Rights Reserved.
* SPDX-License-Identifier: MIT
******************************************************************************/
/*
 * helloworld.c: simple test application
 *
 * This application configures UART 16550 to baud rate 9600.
 * PS7 UART (Zynq) is not initialized by this application, since
 * bootrom/bsp configures it to baud rate 115200
 *
 * ------------------------------------------------
 * | UART TYPE   BAUD RATE                        |
 * ------------------------------------------------
 *   uartns550   9600
 *   uartlite    Configurable only in HW design
 *   ps7_uart    115200 (configured by bootrom/bsp)
 */

#include <stdio.h>
#include <string.h>
#include <xstatus.h>
#include "platform.h"
#include "xparameters.h"
#include "xil_printf.h"
#include "xuartps.h"
#include "xaxidma.h"
#include "direction_finder.h"

#define UART_BASEADDR XPAR_UART1_BASEADDR
#define DMA0_BASEADDR XPAR_AXI_DMA_0_BASEADDR
#define DMA1_BASEADDR XPAR_AXI_DMA_1_BASEADDR
#define DMA2_BASEADDR XPAR_AXI_DMA_2_BASEADDR
#define DMA3_BASEADDR XPAR_AXI_DMA_3_BASEADDR

uint32_t dma_addrs[] = {DMA0_BASEADDR, DMA1_BASEADDR, DMA2_BASEADDR, DMA3_BASEADDR};

#ifndef SDT
#define DMA_DEV_ID		XPAR_AXIDMA_0_DEVICE_ID

#ifdef XPAR_AXI_7SDDR_0_S_AXI_BASEADDR
#define DDR_BASE_ADDR		XPAR_AXI_7SDDR_0_S_AXI_BASEADDR
#elif defined (XPAR_MIG7SERIES_0_BASEADDR)
#define DDR_BASE_ADDR	XPAR_MIG7SERIES_0_BASEADDR
#elif defined (XPAR_MIG_0_C0_DDR4_MEMORY_MAP_BASEADDR)
#define DDR_BASE_ADDR	XPAR_MIG_0_C0_DDR4_MEMORY_MAP_BASEADDR
#elif defined (XPAR_PSU_DDR_0_S_AXI_BASEADDR)
#define DDR_BASE_ADDR	XPAR_PSU_DDR_0_S_AXI_BASEADDR
#endif

#else

#ifdef XPAR_PS7_RAM_0_BASEADDRESS
#define DDR_BASE_ADDR		XPAR_PS7_RAM_0_BASEADDRESS
#endif
#endif

#ifndef DDR_BASE_ADDR
#warning CHECK FOR THE VALID DDR ADDRESS IN XPARAMETERS.H, \
DEFAULT SET TO 0x01000000
#define MEM_BASE_ADDR		0x01000000
#else
#define MEM_BASE_ADDR		(DDR_BASE_ADDR + 0x1000000)
#endif

#define TX_BUFFER_BASE		(MEM_BASE_ADDR + 0x00100000)
#define RX_BUFFER_BASE		(MEM_BASE_ADDR + 0x00300000)
#define RX_BUFFER_HIGH		(MEM_BASE_ADDR + 0x004FFFFF)


//uint8_t samples[TRANSFORM_SIZE*SAMPLE_SIZE];
//uint8_t spectrum[TRANSFORM_SIZE*SAMPLE_SIZE];

uint8_t* samples = (uint8_t*)TX_BUFFER_BASE;
uint8_t* spectrum = (uint8_t*)RX_BUFFER_BASE;

XUartPs_Config *uart_config;
XUartPs Uart_PS;

//XAxiDma_Config* dma_config[4];
//XAxiDma dma_inst[4];
XAxiDma_Config* dma_config;
XAxiDma dma_inst;

int main()
{
    init_platform();

    int Status;
    uart_config = XUartPs_LookupConfig(UART_BASEADDR);
    Status = XUartPs_CfgInitialize(&Uart_PS, uart_config, uart_config->BaseAddress);

	if (Status != XST_SUCCESS) {
		return XST_FAILURE;
	}

    /* Check hardware build. */
	Status = XUartPs_SelfTest(&Uart_PS);
	if (Status != XST_SUCCESS) {
		return XST_FAILURE;
	}

    // for(int i = 0; i < 4; i++)
    // {
        dma_config = XAxiDma_LookupConfig(dma_addrs[0]);
        Status = XAxiDma_CfgInitialize(&dma_inst, dma_config);
        if(Status != XST_SUCCESS)
            return XST_FAILURE; 

        if (XAxiDma_HasSg(&dma_inst)) {
            xil_printf("Device configured as SG mode \r\n");
            return XST_FAILURE;
	    }

        XAxiDma_IntrDisable(&dma_inst, XAXIDMA_IRQ_ALL_MASK,
			    XAXIDMA_DMA_TO_DEVICE);

	    XAxiDma_IntrDisable(&dma_inst, XAXIDMA_IRQ_ALL_MASK,
			    XAXIDMA_DEVICE_TO_DMA);     
    //}

    for (int i = 0; i < 2; ++i) {
        xil_printf("samples[%u] = %p\r\n", i, samples+i);
        xil_printf("spectrum[%u] = %p\r\n", i, spectrum+i);
    }

    print("Hello world from UART\r\n");
    compute_fft();

    print("##########################################");

    while(1);



    const uint8_t cmd_len = 5;
    uint8_t cmd[cmd_len+1], dummy_buf;
    int counter = 0;
    memset(cmd, 0, sizeof(cmd));
    while(1)
    {
        if(XUartPs_IsReceiveData(UART_BASEADDR))
        {
            XUartPs_Recv(&Uart_PS, &cmd[counter], 1);
            xil_printf("%c", cmd[counter]);
            counter++;
        }

        if(counter == cmd_len && strncmp((char*)cmd, ":SD", 3) == 0)
        {
            counter = 0;
            int ch_id = get_ch_id((char*)cmd);
            XUartPs_Recv(&Uart_PS, &dummy_buf, 1);
            print("Received SD cmd\r\n");            
            fetch_samples(&samples[ch_id], ch_id, TRANSFORM_SIZE*SAMPLE_SIZE);
        }
        else if(counter == cmd_len && all_ch_have_data() && strncmp((char*)cmd, ":ST", 3) == 0)
        {
            counter = 0;
            int ch_id = get_ch_id((char*)cmd);
            print("Received ST cmd\r\n");
            send_spectrum(spectrum, ch_id, TRANSFORM_SIZE*SAMPLE_SIZE);
        }
        else if(counter == cmd_len-1 && strncmp((char*)cmd, ":SI\r", 3) == 0)
        {
            counter = 0;
            print("Received SI cmd\r\n");
            compute_fft();
        }   

        if(counter == cmd_len)
        {
            counter = 0;
        }
    

    }
    // fetch_samples(samples);
    // initiate_transfers(samples);
    // compute_spectrum(samples);
    // send_spectrum(samples);
    
    return 0;
}
