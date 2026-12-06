`timescale 1ns / 1ps

module tb_REQ_RESET_ON_START_STOP;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal DUT state access (for verification)
    // We need to probe internal signals. Since we cannot modify DUT,
    // we use hierarchical paths. Icarus Verilog supports this.
    // Note: The DUT must be compiled with debug access or these paths must be valid.
    // We assume the DUT instance name is 'dut'.
    // If the DUT is not instantiated with a specific name, we'll use 'dut' here.

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Pull-up for sda (weak pull-up to model open-drain)
    pullup(sda);

    // Clock generation
    // I2C clock period: 10us (100kHz)
    localparam SCL_PERIOD = 10000; // in ns
    localparam SCL_HALF = SCL_PERIOD / 2;

    // Task to generate SCL pulses
    task automatic scl_pulse(int count = 1);
        for (int i = 0; i < count; i++) begin
            #(SCL_HALF) scl = 1'b1;
            #(SCL_HALF) scl = 1'b0;
        end
    endtask

    // Task to drive SDA (master side)
    // We need a way to drive SDA low. Since it's an inout with pullup,
    // we can use a reg that drives a tri-state buffer or just use force/release.
    // For simplicity, we'll use a helper wire and a driver.
    reg sda_drive_en;
    reg sda_drive_val;
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;

    // Task to set SDA value
    task automatic set_sda(bit val);
        sda_drive_en = 1'b1;
        sda_drive_val = val;
    endtask

    task automatic release_sda();
        sda_drive_en = 1'b0;
    endtask

    // Task to generate start condition
    task automatic i2c_start();
        scl = 1'b1;
        set_sda(1'b1);
        #(SCL_HALF/2);
        set_sda(1'b0);
        #(SCL_HALF/2);
        scl = 1'b0;
        release_sda();
        #(SCL_HALF);
    endtask

    // Task to generate stop condition
    task automatic i2c_stop();
        scl = 1'b0;
        set_sda(1'b0);
        #(SCL_HALF/2);
        scl = 1'b1;
        #(SCL_HALF/2);
        set_sda(1'b1);
        #(SCL_HALF/2);
        scl = 1'b0;
        release_sda();
        #(SCL_HALF);
    endtask

    // Task to send a byte and get ack
    task automatic send_byte(input [7:0] data);
        for (int i = 7; i >= 0; i--) begin
            set_sda(data[i]);
            scl_pulse(1);
        end
        // Release SDA for ack
        release_sda();
        scl_pulse(1); // 9th clock for ack
    endtask

    // Task to read a byte and send ack/nack
    task automatic read_byte(output [7:0] data, input bit ack);
        release_sda();
        for (int i = 7; i >= 0; i--) begin
            scl = 1'b0;
            #(SCL_HALF/2);
            scl = 1'b1;
            #(SCL_HALF/4);
            data[i] = sda;
            #(SCL_HALF/4);
            scl = 1'b0;
            #(SCL_HALF/2);
        end
        // Send ack/nack
        set_sda(ack ? 1'b0 : 1'b1);
        scl_pulse(1);
        release_sda();
    endtask

    // Helper to check internal state
    task automatic check_state(input [2:0] expected, string msg);
        if (dut.state !== expected) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: state expected %0d, got %0d", msg, expected, dut.state);
        end
    endtask

    task automatic check_sda_o(input expected, string msg);
        if (dut.sda_o !== expected) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: sda_o expected %0d, got %0d", msg, expected, dut.sda_o);
        end
    endtask

    task automatic check_ld(input expected, string msg);
        if (dut.ld !== expected) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: ld expected %0d, got %0d", msg, expected, dut.ld);
        end
    endtask

    // Main test
    initial begin
        // Initialize
        scl = 1'b0;
        sda_drive_en = 1'b0;
        sda_drive_val = 1'b0;

        // Wait for initial stabilization
        #100;

        // Verify initial idle state
        check_state(3'b000, "initial state");
        check_sda_o(1'b1, "initial sda_o");
        check_ld(1'b0, "initial ld");

        // --- Test 1: Start condition resets FSM ---
        $display("Test 1: Start condition reset");
        // First, get into a non-idle state by starting a transaction
        i2c_start();
        // Send address + write bit
        send_byte({I2C_ADR, 1'b0});
        // Should be in slave_ack or get_mem_adr state now
        // Check that we are not in idle
        if (dut.state == 3'b000) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] After address, state should not be idle");
        end

        // Now generate a start condition (repeated start)
        // This should reset the FSM to idle, release sda_o, and assert ld
        i2c_start();

        // Check reset behavior
        check_state(3'b000, "after repeated start");
        check_sda_o(1'b1, "after repeated start sda_o");
        check_ld(1'b1, "after repeated start ld");

        // Release ld after a bit (it's a pulse)
        #100;
        check_ld(1'b0, "ld after pulse");

        // --- Test 2: Stop condition resets FSM ---
        $display("Test 2: Stop condition reset");
        // Get into a non-idle state again
        // Send address
        send_byte({I2C_ADR, 1'b0});
        if (dut.state == 3'b000) begin
            $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] After address for stop test, state should not be idle");
        end

        // Generate stop condition
        i2c_stop();

        // Check reset behavior
        check_state(3'b000, "after stop");
        check_sda_o(1'b1, "after stop sda_o");
        check_ld(1'b1, "after stop ld");

        #100;
        check_ld(1'b0, "ld after stop pulse");

        // --- Test 3: Start during data transfer resets ---
        $display("Test 3: Start during data transfer");
        i2c_start();
        send_byte({I2C_ADR, 1'b0}); // Address + write
        send_byte(8'h00); // Memory address 0
        // Now in data state, send a data byte partially?
        // Actually, let's send a few bits then start
        send_byte(8'h55); // Write data
        // After this, we are in data_ack or data state
        // Now generate start
        i2c_start();
        check_state(3'b000, "start during data");
        check_sda_o(1'b1, "start during data sda_o");
        check_ld(1'b1, "start during data ld");
        #100;

        // --- Test 4: Stop during data transfer resets ---
        $display("Test 4: Stop during data transfer");
        i2c_start();
        send_byte({I2C_ADR, 1'b0}); // Address + write
        send_byte(8'h01); // Memory address 1
        send_byte(8'hAA); // Write data
        // Now generate stop
        i2c_stop();
        check_state(3'b000, "stop during data");
        check_sda_o(1'b1, "stop during data sda_o");
        check_ld(1'b1, "stop during data ld");
        #100;

        // --- Test 5: Start during read operation resets ---
        $display("Test 5: Start during read operation");
        i2c_start();
        send_byte({I2C_ADR, 1'b0}); // Address + write
        send_byte(8'h02); // Memory address 2
        // Now repeated start for read
        i2c_start();
        send_byte({I2C_ADR, 1'b1}); // Address + read
        // Now in data state for read, DUT is sending data
        // Generate start during read
        // We need to let it start sending, then interrupt
        // Wait for a few SCL cycles
        scl_pulse(2);
        i2c_start();
        check_state(3'b000, "start during read");
        check_sda_o(1'b1, "start during read sda_o");
        check_ld(1'b1, "start during read ld");
        #100;

        // --- Test 6: Stop during read operation resets ---
        $display("Test 6: Stop during read operation");
        i2c_start();
        send_byte({I2C_ADR, 1'b0}); // Address + write
        send_byte(8'h03); // Memory address 3
        i2c_start();
        send_byte({I2C_ADR, 1'b1}); // Address + read
        scl_pulse(2);
        i2c_stop();
        check_state(3'b000, "stop during read");
        check_sda_o(1'b1, "stop during read sda_o");
        check_ld(1'b1, "stop during read ld");
        #100;

        // --- Test 7: Start from idle (should stay idle, but ld asserted) ---
        $display("Test 7: Start from idle");
        // Ensure we are in idle
        i2c_stop(); // Just in case
        #100;
        check_state(3'b000, "pre-start idle");
        i2c_start();
        check_state(3'b000, "start from idle state"); // Should remain idle until address
        check_sda_o(1'b1, "start from idle sda_o");
        check_ld(1'b1, "start from idle ld");
        #100;

        // --- Test 8: Stop from idle (should stay idle, ld asserted) ---
        $display("Test 8: Stop from idle");
        i2c_start(); // Need a start before stop
        #100;
        i2c_stop();
        check_state(3'b000, "stop from idle state");
        check_sda_o(1'b1, "stop from idle sda_o");
        check_ld(1'b1, "stop from idle ld");
        #100;

        $display("PASS: [REQ_RESET_ON_START_STOP]");
        $finish;
    end

endmodule
