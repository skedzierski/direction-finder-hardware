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
#include "platform.h"
#include "xil_printf.h"

#define BRAM0_BASE 0x40000000


int main()
{
    init_platform();

    print("Hello World\n\r");
    const int BRAM_SIZE = 4096;
    int* BRAM = (int*)BRAM0_BASE;
    xil_printf("High addr: %p\n\r", BRAM0_BASE+4096*4);
    for(int i = 0; i < BRAM_SIZE; i++)
        *(BRAM+i) = (0xa + i) % 256;
    for(int i =0; i < BRAM_SIZE; i++)
        xil_printf("%d: %d\n\r", i, *(BRAM+i));
    xil_printf("goodbye\n");
    cleanup_platform();
}
