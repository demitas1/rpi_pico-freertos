/**
 * LED Blink - FreeRTOS on Raspberry Pi Pico
 *
 * オンボードLED（GPIO25）を点滅させるシンプルなFreeRTOSタスク
 */

#include <stdio.h>
#include "pico/stdlib.h"
#include "FreeRTOS.h"
#include "task.h"

/* Pico オンボードLED */
#define LED_PIN 25

/* タスク優先度 */
#define LED_TASK_PRIORITY (tskIDLE_PRIORITY + 1)

/**
 * LED点滅タスク
 */
void vLedTask(void *pvParameters)
{
    (void)pvParameters;

    /* GPIOの初期化 */
    gpio_init(LED_PIN);
    gpio_set_dir(LED_PIN, GPIO_OUT);

    printf("LED Task started on core %d\n", get_core_num());

    for (;;)
    {
        gpio_put(LED_PIN, 1);
        vTaskDelay(pdMS_TO_TICKS(500));

        gpio_put(LED_PIN, 0);
        vTaskDelay(pdMS_TO_TICKS(500));
    }
}

/**
 * メイン関数
 */
int main(void)
{
    /* 標準I/Oの初期化（USB CDC） */
    stdio_init_all();

    printf("=== FreeRTOS LED Blink ===\n");
    printf("Raspberry Pi Pico (RP2040)\n");

    /* LEDタスクの作成 */
    xTaskCreate(
        vLedTask,
        "LED",
        configMINIMAL_STACK_SIZE,
        NULL,
        LED_TASK_PRIORITY,
        NULL
    );

    /* スケジューラの開始（戻らない） */
    vTaskStartScheduler();

    /* ここには到達しない */
    for (;;)
    {
    }

    return 0;
}
