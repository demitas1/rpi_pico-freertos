#![no_std]
#![no_main]

use defmt::info;
use embassy_executor::Spawner;
use embassy_rp::gpio::{Level, Output};
use embassy_time::Timer;
use {defmt_rtt as _, panic_probe as _};

#[embassy_executor::main]
async fn main(_spawner: Spawner) {
    let p = embassy_rp::init(Default::default());

    // GPIO25 is the onboard LED on both Pico (RP2040) and Pico 2 (RP2350)
    let mut led = Output::new(p.PIN_25, Level::Low);

    loop {
        info!("LED on");
        led.set_high();
        Timer::after_millis(1000).await;

        info!("LED off");
        led.set_low();
        Timer::after_millis(1000).await;
    }
}
