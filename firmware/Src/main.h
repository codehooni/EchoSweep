#pragma once

// Include
#include <stdint.h>

// Structures
typedef struct {
    volatile uint32_t CR;
    volatile uint32_t PLLCFGR;
    volatile uint32_t CFGR;
    volatile uint32_t CIR;
    volatile uint32_t AHB1RSTR;
    volatile uint32_t AHB2RSTR;
    volatile uint32_t AHB3RSTR;
    uint32_t RES0;
    volatile uint32_t APB1RSTR;
    volatile uint32_t APB2RSTR;
    uint32_t RES1[2];
    volatile uint32_t AHB1ENR;   // 0: GPIOA, 1: GPIOB, 2: GPIOC, 6: GPIOG
    volatile uint32_t AHB2ENR;
    volatile uint32_t AHB3ENR;
    uint32_t RES2;
    volatile uint32_t APB1ENR;   // 0: TIM2, 2: TIM4
    volatile uint32_t APB2ENR;   // 4: USART1, 14: SYSCFG
    uint32_t RES3[2];
}RCC_t;

typedef struct {
    volatile uint32_t MODER;     // 00: 입력, 01: 출력, 10: AF
    volatile uint32_t OTYPER;
    volatile uint32_t OSPEEDR;
    volatile uint32_t PUPDR;     // 00: 없음, 01: 풀업, 10: 풀다운
    volatile uint32_t IDR;
    volatile uint32_t ODR;
    volatile uint32_t BSRR;
    volatile uint32_t LCKR;
    volatile uint32_t AFR[2];    // AFR[0]: 핀 0~7, AFR[1]: 핀 8~15
}GPIOx_t;

typedef struct {
    volatile uint32_t MEMRMP;
    volatile uint32_t PMC;
    volatile uint32_t EXTICR[4]; // EXTICR[3] => [3:0] : 0010 (PC[12])
    uint32_t RES0[2];
    volatile uint32_t CMPCR;
    uint32_t RES1[2];
    volatile uint32_t CFGR;
}SYSCFG_t;

typedef struct {
    volatile uint32_t IMR;       // 12
    volatile uint32_t EMR;
    volatile uint32_t RTSR;      // 12 (풀다운: 누를 때 상승 에지)
    volatile uint32_t FTSR;
    volatile uint32_t SWIER;
    volatile uint32_t PR;        // 12 (1을 써서 클리어)
}EXTI_t;

typedef struct {
    volatile uint32_t CR1;       // 0: CEN, 7: ARPE
    volatile uint32_t CR2;
    volatile uint32_t SMCR;
    volatile uint32_t DIER;      // 0: UIE, 2: CC2IE
    volatile uint32_t SR;        // 0: UIF, 2: CC2IF
    volatile uint32_t EGR;       // 0: UG
    volatile uint32_t CCMR1;     // 서보(CH1): 3: OC1PE, [6:4]: OC1M / Echo(CH2): [9:8]: CC2S, [15:12]: IC2F
    volatile uint32_t CCMR2;
    volatile uint32_t CCER;      // 0: CC1E, 4: CC2E, 5: CC2P, 7: CC2NP
    volatile uint32_t CNT;
    volatile uint32_t PSC;       // 16 - 1 (1us)
    volatile uint32_t ARR;       // TIM2: 20000 - 1 (20ms), TIM4: 65535
    volatile uint32_t RCR;
    volatile uint32_t CCR[4];    // CCR[0] = CCR1 (서보), CCR[1] = CCR2 (Echo)
    volatile uint32_t BDTR;
    volatile uint32_t DCR;
    volatile uint32_t DMAR;
    volatile uint32_t OR;        // TIM2, 5, 11 전용
}TIMx_t;

typedef struct {
    volatile uint32_t SR;        // 5: RXNE, 7: TXE
    volatile uint32_t DR;
    volatile uint32_t BRR;       // 16MHz / 115200 => 139
    volatile uint32_t CR1;       // 2: RE, 3: TE, 5: RXNEIE, 13: UE
    volatile uint32_t CR2;
    volatile uint32_t CR3;
    volatile uint32_t GTPR;
}USART_t;

typedef struct {
    volatile uint32_t CTRL;      // 0: ENABLE, 1: TICKINT, 2: CLKSOURCE
    volatile uint32_t LOAD;      // 16000 - 1 (1ms)
    volatile uint32_t VAL;
    volatile uint32_t CALIB;
}SYSTICK_t;

typedef struct {
    volatile uint32_t ISER[8]; uint32_t RES0[24]; // ISER[n / 32] = (1 << (n % 32))
    volatile uint32_t ICER[8]; uint32_t RES1[24];
    volatile uint32_t ISPR[8]; uint32_t RES2[24];
    volatile uint32_t ICPR[8]; uint32_t RES3[24];
    volatile uint32_t IABR[8]; uint32_t RES4[56];
    volatile uint8_t IPR[240];
}NVIC_t;

// Define
#define APB1_BASE        0x40000000
#define APB2_BASE        0x40010000
#define AHB1_BASE        0x40020000
#define SYSCRS_BASE      0xE000E000

#define RCC_BASE         (AHB1_BASE + 0x3800)
#define GPIOA_BASE       (AHB1_BASE + 0x0000)
#define GPIOB_BASE       (AHB1_BASE + 0x0400)
#define GPIOC_BASE       (AHB1_BASE + 0x0800)
#define GPIOG_BASE       (AHB1_BASE + 0x1800)
#define SYSCFG_BASE      (APB2_BASE + 0x3800)
#define EXTI_BASE        (APB2_BASE + 0x3C00)
#define TIM2_BASE        (APB1_BASE + 0x0000)
#define TIM3_BASE        (APB1_BASE + 0x0400)
#define TIM4_BASE        (APB1_BASE + 0x0800)
#define USART1_BASE      (APB2_BASE + 0x1000)
#define SYSTICK_BASE     (SYSCRS_BASE + 0x0010)
#define NVIC_BASE        (SYSCRS_BASE + 0x0100)

#define RCC              ((RCC_t *)     RCC_BASE)
#define GPIOA            ((GPIOx_t *)   GPIOA_BASE)
#define GPIOB            ((GPIOx_t *)   GPIOB_BASE)
#define GPIOC            ((GPIOx_t *)   GPIOC_BASE)
#define GPIOG            ((GPIOx_t *)   GPIOG_BASE)
#define SYSCFG           ((SYSCFG_t *)  SYSCFG_BASE)
#define EXTI             ((EXTI_t *)    EXTI_BASE)
#define TIM2             ((TIMx_t *)    TIM2_BASE)
#define TIM3             ((TIMx_t *)    TIM3_BASE)
#define TIM4             ((TIMx_t *)    TIM4_BASE)
#define USART1           ((USART_t *)   USART1_BASE)
#define SYSTICK          ((SYSTICK_t *) SYSTICK_BASE)
#define NVIC             ((NVIC_t *)    NVIC_BASE)

#define PIN(n)           (1U << (n))
#define BS(n)            (1U << (n))
#define BR(n)            (1U << ((n) + 16))

#define GPIOAEN          PIN(0)      // AHB1ENR
#define GPIOBEN          PIN(1)      // AHB1ENR
#define GPIOCEN          PIN(2)      // AHB1ENR
#define GPIOGEN          PIN(6)      // AHB1ENR
#define TIM2EN           PIN(0)      // APB1ENR
#define TIM3EN           PIN(1)      // APB1ENR
#define TIM4EN           PIN(2)      // APB1ENR
#define USART1EN         PIN(4)      // APB2ENR
#define SYSCFGEN         PIN(14)     // APB2ENR

#define SERVO_PIN        5           // PA5,  AF1 (TIM2_CH1)
#define TRIG_PIN         9           // PG9,  출력
#define ECHO_PIN         7           // PB7,  AF2 (TIM4_CH2)
#define BTN_PIN          12          // PC12, 입력
#define LED_PIN          11          // PC11, 출력
#define BUZZER_PIN       8           // PC8,  AF2 (TIM3_CH3)
#define TX_PIN           9           // PA9,  AF7 (USART1_TX)
#define RX_PIN           10          // PA10, AF7 (USART1_RX)

#define NEAR_CM          40          // 이 거리 안이면 LED 깜빡임 (앱에서 바꿀 수 있음)
#define VERY_NEAR_CM     15          // 이 거리 안이면 LED 계속 켜짐
#define FAR_COUNT        5           // 이만큼 연속으로 안 보이면 경고 끔 (60ms x 5 = 0.3초)

// 0: 패시브 부저 (2.7kHz 소리를 만들어 줌), 1: 액티브 부저 (켜기만 하면 소리가 남)
#define BUZZER_ACTIVE    0
#define BUZZER_PERIOD    370         // us. 1,000,000 / 370 = 2.7kHz

#define ANGLE_MIN        15          // 서보가 끝에 걸리지 않게 막는 범위
#define ANGLE_MAX        165

#define TIM4_POS         30
#define USART1_POS       37
#define EXTI15_10_POS    40

// Functions
void EXTI15_10_IRQHandler(void);
void TIM4_IRQHandler(void);
void USART1_IRQHandler(void);
void SysTick_Handler(void);
