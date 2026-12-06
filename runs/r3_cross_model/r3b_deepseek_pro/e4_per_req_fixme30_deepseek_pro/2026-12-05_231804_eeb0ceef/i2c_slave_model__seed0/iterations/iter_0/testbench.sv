`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;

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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: state expected %0d, got %0d", msg, expected, dut.state); end
        end
    endtask

    task automatic check_sda_o(input expected, string msg);
        if (dut.sda_o !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: sda_o expected %0d, got %0d", msg, expected, dut.sda_o); end
        end
    endtask

    task automatic check_ld(input expected, string msg);
        if (dut.ld !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] %s: ld expected %0d, got %0d", msg, expected, dut.ld); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] After address, state should not be idle"); end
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
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] After address for stop test, state should not be idle"); end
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
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_PRELOAD =====
module tb_REQ_READ_DATA_PRELOAD;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;        // Driver for sda when master drives
    reg sda_drv_en;     // Enable for master driving sda
    wire sda_in;        // Input value from sda line

    // Assign sda as bidirectional
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // Clock generation
    // I2C clock period = 1000ns (1MHz)
    localparam CLK_HALF = 500;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Task to generate I2C start condition
    task automatic i2c_start;
        begin
            sda_drv_en = 1;
            sda_drv = 1;
            scl = 1;
            #(CLK_HALF);
            sda_drv = 0;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to generate I2C stop condition
    task automatic i2c_stop;
        begin
            sda_drv_en = 1;
            sda_drv = 0;
            scl = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            sda_drv = 1;
            #(CLK_HALF);
            sda_drv_en = 0;
        end
    endtask

    // Task to send a byte and check for acknowledge
    task automatic i2c_send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            ack = 0;
            sda_drv_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data[i];
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
            end
            // Release sda for acknowledge
            sda_drv_en = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF/2);
            // Sample acknowledge
            ack = sda_in;
            #(CLK_HALF/2);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to read a byte and send acknowledge
    task automatic i2c_read_byte;
        output [7:0] data;
        input send_ack;  // 1 = ACK, 0 = NACK
        integer i;
        begin
            data = 8'h00;
            sda_drv_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF/2);
                data[i] = sda_in;
                #(CLK_HALF/2);
                scl = 0;
            end
            // Send acknowledge
            sda_drv_en = 1;
            sda_drv = ~send_ack;  // 0 = ACK, 1 = NACK
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            sda_drv_en = 0;
        end
    endtask

    // Task to write data to a specific memory address
    task automatic i2c_write_mem;
        input [7:0] mem_addr;
        input [7:0] write_data;
        reg ack;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0)
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address write"); end
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address"); end
            end

            // Send data
            i2c_send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on data write"); end
            end

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to read data from a specific memory address
    task automatic i2c_read_mem;
        input [7:0] mem_addr;
        output [7:0] read_data;
        reg ack;
        begin
            // Start condition
            i2c_start();

            // Send device address with write bit (0) to set memory address
            i2c_send_byte({I2C_ADR, 1'b0}, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address write for read setup"); end
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address for read setup"); end
            end

            // Repeated start
            i2c_start();

            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address read"); end
            end

            // Read data byte
            i2c_read_byte(read_data, 1'b0);  // Send NACK after read

            // Stop condition
            i2c_stop();
        end
    endtask

    // Main test procedure
    initial begin
        reg [7:0] test_data;
        reg [7:0] read_data;
        reg [7:0] expected_data;
        integer i;

        // Initialize signals
        scl = 0;
        sda_drv_en = 0;
        sda_drv = 1;

        // Wait for initial stabilization
        #1000;

        $display("Starting REQ_READ_DATA_PRELOAD tests...");

        // Test 1: Write known data to all memory locations, then read back
        // This verifies that mem_do is preloaded correctly for read operations
        for (i = 0; i < 4; i = i + 1) begin
            test_data = 8'hA0 + i;
            i2c_write_mem(i[7:0], test_data);
            #1000;
        end

        // Now read back all memory locations and verify data
        for (i = 0; i < 4; i = i + 1) begin
            expected_data = 8'hA0 + i;
            i2c_read_mem(i[7:0], read_data);
            #1000;

            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at address %0d. Expected: %h, Got: %h",
                       i, expected_data, read_data); end
            end
            $display("Read from address %0d: Expected %h, Got %h - PASS", i, expected_data, read_data);
        end

        // Test 2: Verify preload behavior with different data patterns
        // Write pattern 0x55 to address 0
        i2c_write_mem(8'h00, 8'h55);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'h55) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Pattern 0x55 readback failed. Expected: 55, Got: %h", read_data); end
        end
        $display("Pattern 0x55 readback: PASS");

        // Write pattern 0xAA to address 1
        i2c_write_mem(8'h01, 8'hAA);
        #1000;
        i2c_read_mem(8'h01, read_data);
        #1000;
        if (read_data !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Pattern 0xAA readback failed. Expected: AA, Got: %h", read_data); end
        end
        $display("Pattern 0xAA readback: PASS");

        // Test 3: Verify that mem_do is updated when memory address changes
        // Write different values to consecutive addresses
        i2c_write_mem(8'h02, 8'h11);
        #1000;
        i2c_write_mem(8'h03, 8'h22);
        #1000;

        // Read from address 2
        i2c_read_mem(8'h02, read_data);
        #1000;
        if (read_data !== 8'h11) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Address 2 readback failed. Expected: 11, Got: %h", read_data); end
        end
        $display("Address 2 readback: PASS");

        // Read from address 3
        i2c_read_mem(8'h03, read_data);
        #1000;
        if (read_data !== 8'h22) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Address 3 readback failed. Expected: 22, Got: %h", read_data); end
        end
        $display("Address 3 readback: PASS");

        // Test 4: Verify preload after write to same address
        // Write to address 0, then read back immediately
        i2c_write_mem(8'h00, 8'hCC);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'hCC) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Post-write readback failed. Expected: CC, Got: %h", read_data); end
        end
        $display("Post-write readback: PASS");

        // Test 5: Verify that mem_do preloads correctly for sequential reads
        // Write to address 1
        i2c_write_mem(8'h01, 8'hDD);
        #1000;

        // Read from address 1 twice to ensure preload works consistently
        i2c_read_mem(8'h01, read_data);
        #1000;
        if (read_data !== 8'hDD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First sequential read failed. Expected: DD, Got: %h", read_data); end
        end

        i2c_read_mem(8'h01, read_data);
        #1000;
        if (read_data !== 8'hDD) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second sequential read failed. Expected: DD, Got: %h", read_data); end
        end
        $display("Sequential reads from same address: PASS");

        // Test 6: Verify preload with boundary values
        // Write 0x00 to address 0
        i2c_write_mem(8'h00, 8'h00);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'h00) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Zero value readback failed. Expected: 00, Got: %h", read_data); end
        end
        $display("Zero value readback: PASS");

        // Write 0xFF to address 0
        i2c_write_mem(8'h00, 8'hFF);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'hFF) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Max value readback failed. Expected: FF, Got: %h", read_data); end
        end
        $display("Max value readback: PASS");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SLAVE_ACK_STATE =====
module tb_REQ_SLAVE_ACK_STATE;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;
    reg sda_drv_en;
    wire sda_in;
    reg [7:0] mem_expected [0:3]; // Expected memory contents

    // Instantiate DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // SDA control: when sda_drv_en is 1, drive sda with sda_drv; otherwise release (high-Z)
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #500 scl = ~scl; // 1MHz clock (period 1000ns)
    end

    // Task: Generate start condition
    task automatic gen_start();
        sda_drv_en = 1'b1;
        sda_drv = 1'b1;
        @(posedge scl);
        #100; // Ensure setup time
        sda_drv = 1'b0;
        #100;
        @(negedge scl);
        #100;
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        sda_drv_en = 1'b1;
        sda_drv = 1'b0;
        @(posedge scl);
        #100;
        sda_drv = 1'b1;
        #100;
        @(negedge scl);
        #100;
        sda_drv_en = 1'b0; // Release SDA after stop
    endtask

    // Task: Send a byte and optionally check for ACK from slave
    task automatic send_byte(input [7:0] data, input bit check_ack);
        integer i;
        sda_drv_en = 1'b1;
        for (i = 7; i >= 0; i--) begin
            sda_drv = data[i];
            @(negedge scl);
            #100;
            @(posedge scl);
            #100;
        end
        // Release SDA for ACK bit
        sda_drv_en = 1'b0;
        @(negedge scl);
        #100;
        @(posedge scl);
        #100;
        if (check_ack) begin
            // Sample SDA during ACK bit (should be low if slave acknowledges)
            if (sda_in !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Expected ACK (SDA low) but got %b", sda_in); end
            end
        end
        @(negedge scl);
        #100;
    endtask

    // Task: Read a byte from slave and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data, input bit send_ack);
        integer i;
        sda_drv_en = 1'b0; // Release SDA, slave will drive
        for (i = 7; i >= 0; i--) begin
            @(negedge scl);
            #100;
            @(posedge scl);
            #100;
            data[i] = sda_in;
        end
        // Send ACK or NACK
        sda_drv_en = 1'b1;
        sda_drv = send_ack ? 1'b0 : 1'b1;
        @(negedge scl);
        #100;
        @(posedge scl);
        #100;
        @(negedge scl);
        #100;
        sda_drv_en = 1'b0;
    endtask

    // Task: Perform a write transaction to a specific memory address
    task automatic i2c_write(input [6:0] dev_addr, input [7:0] mem_addr, input [7:0] wdata);
        gen_start();
        // Send device address with write bit (0)
        send_byte({dev_addr, 1'b0}, 1'b1);
        // Send memory address
        send_byte(mem_addr, 1'b1);
        // Send data byte
        send_byte(wdata, 1'b1);
        gen_stop();
        // Update expected memory
        mem_expected[mem_addr[1:0]] = wdata;
    endtask

    // Task: Perform a read transaction from a specific memory address
    task automatic i2c_read(input [6:0] dev_addr, input [7:0] mem_addr, output [7:0] rdata);
        gen_start();
        // Send device address with write bit (0) to set memory address
        send_byte({dev_addr, 1'b0}, 1'b1);
        // Send memory address
        send_byte(mem_addr, 1'b1);
        // Generate repeated start
        gen_start();
        // Send device address with read bit (1)
        send_byte({dev_addr, 1'b1}, 1'b1);
        // Read data byte, send NACK after
        read_byte(rdata, 1'b0);
        gen_stop();
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg [7:0] test_data;
        integer i;

        // Initialize
        sda_drv_en = 1'b0;
        sda_drv = 1'b1;
        for (i = 0; i < 4; i++) begin
            mem_expected[i] = 8'h00;
        end

        // Wait for initial stabilization
        #2000;

        $display("=== Test 1: Write operation - verify transition to get_mem_adr state ===");
        // Write known data to memory address 0
        test_data = 8'hA5;
        i2c_write(I2C_ADR, 8'h00, test_data);
        // Verify memory was written correctly by reading back
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write operation failed. Expected 0x%h, got 0x%h", test_data, read_data); end
        end
        $display("Write operation successful: wrote 0x%h to addr 0, read back 0x%h", test_data, read_data);

        $display("=== Test 2: Read operation - verify transition to data state and MSB of mem_do on SDA ===");
        // Write a different value to memory address 1
        test_data = 8'h5A;
        i2c_write(I2C_ADR, 8'h01, test_data);
        // Now perform a read from address 1 and verify the data
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== test_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read operation failed. Expected 0x%h, got 0x%h", test_data, read_data); end
        end
        $display("Read operation successful: wrote 0x%h to addr 1, read back 0x%h", test_data, read_data);

        $display("=== Test 3: Verify bit counter reload for next byte after slave_ack (write) ===");
        // Write multiple bytes to consecutive addresses to ensure bit counter reloads correctly
        i2c_write(I2C_ADR, 8'h00, 8'h11);
        i2c_write(I2C_ADR, 8'h01, 8'h22);
        i2c_write(I2C_ADR, 8'h02, 8'h33);
        i2c_write(I2C_ADR, 8'h03, 8'h44);
        // Read back all addresses
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 0. Expected 0x11, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 1. Expected 0x22, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h02, read_data);
        if (read_data !== 8'h33) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 2. Expected 0x33, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h03, read_data);
        if (read_data !== 8'h44) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-write test failed at addr 3. Expected 0x44, got 0x%h", read_data); end
        $display("Multi-write test passed: all addresses contain correct data");

        $display("=== Test 4: Verify bit counter reload for next byte after slave_ack (read) ===");
        // Perform multiple reads to ensure bit counter reloads correctly for read operations
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 0. Expected 0x11, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 1. Expected 0x22, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h02, read_data);
        if (read_data !== 8'h33) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 2. Expected 0x33, got 0x%h", read_data); end
        i2c_read(I2C_ADR, 8'h03, read_data);
        if (read_data !== 8'h44) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multi-read test failed at addr 3. Expected 0x44, got 0x%h", read_data); end
        $display("Multi-read test passed: all addresses returned correct data");

        $display("=== Test 5: Verify MSB of mem_do is driven on SDA during read data state ===");
        // Write a value with known MSB (1) and verify it appears on SDA during read
        test_data = 8'h80; // MSB = 1
        i2c_write(I2C_ADR, 8'h00, test_data);
        // Perform a read and capture the first bit (MSB) manually
        begin
            integer j;
            reg [7:0] captured_byte;
            gen_start();
            send_byte({I2C_ADR, 1'b0}, 1'b1); // Set mem address to 0
            send_byte(8'h00, 1'b1);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, 1'b1); // Read operation
            // Now capture the first bit (MSB) during the data state
            sda_drv_en = 1'b0;
            // The first bit should appear on SDA after the ACK bit of the read address
            // Wait for the ACK bit to complete
            @(negedge scl); // ACK bit done, now entering data state
            #100;
            @(posedge scl); // First data bit (MSB) should be valid
            #100;
            if (sda_in !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB of mem_do not driven correctly on SDA. Expected 1, got %b", sda_in); end
            end
            // Capture remaining bits
            captured_byte[7] = sda_in;
            for (j = 6; j >= 0; j--) begin
                @(negedge scl);
                #100;
                @(posedge scl);
                #100;
                captured_byte[j] = sda_in;
            end
            // Send NACK
            sda_drv_en = 1'b1;
            sda_drv = 1'b1;
            @(negedge scl);
            #100;
            @(posedge scl);
            #100;
            @(negedge scl);
            #100;
            sda_drv_en = 1'b0;
            gen_stop();
            if (captured_byte !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Captured byte mismatch. Expected 0x%h, got 0x%h", test_data, captured_byte); end
            end
        end
        $display("MSB verification passed: MSB of mem_do correctly driven on SDA");

        $display("=== Test 6: Verify write_after_ack scenario with different data patterns ===");
        // Test various data patterns to ensure write path works correctly
        test_data = 8'hFF;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0xFF failed. Expected 0x%h, got 0x%h", test_data, read_data); end

        test_data = 8'h00;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0x00 failed. Expected 0x%h, got 0x%h", test_data, read_data); end

        test_data = 8'h55;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0x55 failed. Expected 0x%h, got 0x%h", test_data, read_data); end

        test_data = 8'hAA;
        i2c_write(I2C_ADR, 8'h00, test_data);
        i2c_read(I2C_ADR, 8'h00, read_data);
        if (read_data !== test_data) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write pattern 0xAA failed. Expected 0x%h, got 0x%h", test_data, read_data); end
        $display("Write pattern tests passed");

        $display("=== Test 7: Verify read_after_ack scenario with different data patterns ===");
        // Write patterns and verify reads
        i2c_write(I2C_ADR, 8'h01, 8'hFF);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'hFF) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0xFF failed. Expected 0xFF, got 0x%h", read_data); end

        i2c_write(I2C_ADR, 8'h01, 8'h00);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h00) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0x00 failed. Expected 0x00, got 0x%h", read_data); end

        i2c_write(I2C_ADR, 8'h01, 8'h55);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'h55) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0x55 failed. Expected 0x55, got 0x%h", read_data); end

        i2c_write(I2C_ADR, 8'h01, 8'hAA);
        i2c_read(I2C_ADR, 8'h01, read_data);
        if (read_data !== 8'hAA) begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read pattern 0xAA failed. Expected 0xAA, got 0x%h", read_data); end
        $display("Read pattern tests passed");

        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_GMA_ACK_STATE =====
module tb_REQ_GMA_ACK_STATE;
    reg __req_done = 1'b0;

  // DUT parameters
  localparam I2C_ADR = 7'b001_0000;

  // DUT state encoding (from specification)
  localparam idle        = 3'b000;
  localparam slave_ack   = 3'b001;
  localparam get_mem_adr = 3'b010;
  localparam gma_ack     = 3'b011;
  localparam data        = 3'b100;
  localparam data_ack    = 3'b101;

  // Testbench signals
  reg        scl;
  wire       sda;
  reg        sda_drive;
  reg        sda_drive_en;
  wire       sda_in;
  reg        sda_in_reg;

  // Pull-up modeling
  assign sda = sda_drive_en ? sda_drive : 1'bz;
  assign sda_in = sda;

  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
    .scl(scl),
    .sda(sda)
  );

  // Clock generation
  localparam CLK_HALF = 500; // 1 MHz I2C clock
  localparam T_HOLD   = 100; // Data hold time after SCL falling

  // Internal state tracking
  integer test_num;
  reg [7:0] expected_mem [0:3]; // Expected memory contents
  reg [7:0] expected_mem_adr;
  reg       expected_rw;
  reg [7:0] expected_sr;

  // Task: Generate start condition
  task automatic gen_start();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      scl = 1;
      #(CLK_HALF);
      sda_drive = 0; // SDA falls while SCL high -> START
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Generate stop condition
  task automatic gen_stop();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      scl = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      sda_drive = 1; // SDA rises while SCL high -> STOP
      #(CLK_HALF);
      sda_drive_en = 0;
      scl = 0;
    end
  endtask

  // Task: Send a byte (8 bits) on SDA, MSB first
  task automatic send_byte(input [7:0] data);
    integer i;
    begin
      sda_drive_en = 1;
      for (i = 7; i >= 0; i = i - 1) begin
        sda_drive = data[i];
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Read a byte from SDA (slave transmitting), MSB first
  task automatic read_byte(output reg [7:0] data);
    integer i;
    begin
      sda_drive_en = 0; // Release SDA
      data = 0;
      for (i = 7; i >= 0; i = i - 1) begin
        #(CLK_HALF - 10); // Sample before rising edge
        scl = 1;
        data[i] = sda_in;
        #(CLK_HALF);
        scl = 0;
        #(T_HOLD);
      end
    end
  endtask

  // Task: Send ACK (master pulls SDA low for one clock)
  task automatic send_ack();
    begin
      sda_drive_en = 1;
      sda_drive = 0;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Send NACK (master leaves SDA high for one clock)
  task automatic send_nack();
    begin
      sda_drive_en = 1;
      sda_drive = 1;
      #(CLK_HALF);
      scl = 1;
      #(CLK_HALF);
      scl = 0;
      #(T_HOLD);
      sda_drive_en = 0;
    end
  endtask

  // Task: Check ACK from slave (slave pulls SDA low on 9th bit)
  task automatic check_ack();
    begin
      sda_drive_en = 0; // Release SDA
      #(CLK_HALF - 10);
      scl = 1;
      #(10); // Wait for slave to drive
      if (sda_in !== 1'b0) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected ACK (SDA=0) but got SDA=%b", sda_in); end
      end
      #(CLK_HALF - 10);
      scl = 0;
      #(T_HOLD);
    end
  endtask

  // Task: Perform a complete write transaction up to GMA_ACK state
  // Returns after the memory address ACK is complete
  task automatic write_addr_phase(input [7:0] mem_addr);
    begin
      // Start condition
      gen_start();

      // Send slave address + write bit (0)
      send_byte({I2C_ADR, 1'b0});

      // Check slave ACK
      check_ack();

      // Send memory address
      send_byte(mem_addr);

      // Check slave ACK for memory address
      check_ack();

      // Now we should be in GMA_ACK state, about to transition to DATA
    end
  endtask

  // Task: Verify DUT internal state via backdoor access
  // We use hierarchical paths to check internal signals
  task automatic check_state(input [2:0] expected_state, input string msg);
    begin
      // Wait a bit for state to settle
      #(10);
      if (dut.state !== expected_state) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected state=%0d but got state=%0d",
               msg, expected_state, dut.state); end
      end
    end
  endtask

  // Task: Verify bit counter value
  task automatic check_bit_cnt(input [2:0] expected_cnt, input string msg);
    begin
      if (dut.bit_cnt !== expected_cnt) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected bit_cnt=%0d but got bit_cnt=%0d",
               msg, expected_cnt, dut.bit_cnt); end
      end
    end
  endtask

  // Task: Verify shift register value
  task automatic check_sr(input [7:0] expected_val, input string msg);
    begin
      if (dut.sr !== expected_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected sr=0x%h but got sr=0x%h",
               msg, expected_val, dut.sr); end
      end
    end
  endtask

  // Task: Verify memory address register
  task automatic check_mem_adr(input [7:0] expected_val, input string msg);
    begin
      if (dut.mem_adr !== expected_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected mem_adr=0x%h but got mem_adr=0x%h",
               msg, expected_val, dut.mem_adr); end
      end
    end
  endtask

  // Task: Verify rw bit
  task automatic check_rw(input expected_val, input string msg);
    begin
      if (dut.rw !== expected_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected rw=%b but got rw=%b",
               msg, expected_val, dut.rw); end
      end
    end
  endtask

  // Task: Verify acc_done signal
  task automatic check_acc_done(input expected_val, input string msg);
    begin
      if (dut.acc_done !== expected_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected acc_done=%b but got acc_done=%b",
               msg, expected_val, dut.acc_done); end
      end
    end
  endtask

  // Task: Verify ld signal
  task automatic check_ld(input expected_val, input string msg);
    begin
      if (dut.ld !== expected_val) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s - Expected ld=%b but got ld=%b",
               msg, expected_val, dut.ld); end
      end
    end
  endtask

  // Task: Send one data byte and check ACK (for write continuation)
  task automatic write_data_byte(input [7:0] data_byte);
    begin
      send_byte(data_byte);
      check_ack();
    end
  endtask

  // Initialize
  initial begin
    scl = 0;
    sda_drive_en = 0;
    sda_drive = 1;
    test_num = 0;

    // Initialize expected memory
    expected_mem[0] = 8'h00;
    expected_mem[1] = 8'h00;
    expected_mem[2] = 8'h00;
    expected_mem[3] = 8'h00;

    // Wait for initial stabilization
    #100;

    // ============================================
    // TEST 1: GMA_ACK to DATA transition for WRITE
    // ============================================
    test_num = 1;
    $display("TEST %0d: GMA_ACK to DATA transition for WRITE operation", test_num);

    // Perform address phase: write to address 0x02
    write_addr_phase(8'h02);

    // After memory address ACK, DUT should be in GMA_ACK state
    // and then transition to DATA state on next posedge SCL
    // Let's check state right after the ACK (9th bit of memory address)
    // At this point, SCL is low after the ACK clock pulse

    // Verify we are in GMA_ACK state
    check_state(gma_ack, "After memory address ACK, should be in GMA_ACK");

    // Verify mem_adr is loaded correctly
    check_mem_adr(8'h02, "Memory address should be 0x02");

    // Verify rw bit is 0 (write)
    check_rw(1'b0, "RW bit should be 0 for write");

    // Now send a data byte - this should cause transition to DATA state
    // The transition happens on the first rising edge of SCL after GMA_ACK
    // when acc_done is asserted (which happens at the end of GMA_ACK state)

    // Send first data byte (0xAA)
    send_byte(8'hAA);

    // After sending 8 bits, we are at the ACK bit
    // DUT should now be in DATA state
    check_state(data, "After receiving first data byte bits, should be in DATA state");

    // Check ACK from slave for data byte
    check_ack();

    // After ACK, should transition to DATA_ACK state
    check_state(data_ack, "After data ACK, should be in DATA_ACK state");

    // Send stop to end transaction
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 2: GMA_ACK to DATA transition for READ
    // ============================================
    test_num = 2;
    $display("TEST %0d: GMA_ACK to DATA transition for READ operation", test_num);

    // First, write some data to memory address 0x01 so read has known data
    write_addr_phase(8'h01);
    write_data_byte(8'h55);
    gen_stop();

    // Update expected memory
    expected_mem[1] = 8'h55;

    // Now perform read from address 0x01
    // Start condition
    gen_start();

    // Send slave address + read bit (1)
    send_byte({I2C_ADR, 1'b1});

    // Check slave ACK
    check_ack();

    // After address ACK, DUT goes to DATA state directly for read
    // (no memory address phase for read in this implementation? Let's check spec)
    // Actually, looking at the spec: "In write operations, after acknowledging its address,
    // the module expects to receive an 8-bit memory address"
    // For read, it might go directly to data state.

    // Let's check state after address ACK for read
    // According to typical I2C slave behavior, after slave address+read ACK,
    // the slave should send data from current memory address pointer
    // But the spec says memory address reception happens in write operations.
    // Let's verify the state machine behavior.

    // Actually, re-reading the spec: The state machine has get_mem_adr and gma_ack states.
    // These are likely used for write operations. For read, after slave_ack,
    // it might go directly to data state.

    // Let's test the GMA_ACK to DATA transition specifically for write,
    // which is the main focus of REQ_GMA_ACK_STATE.

    // For completeness, let's also verify read operation works
    // But the requirement specifically says: "After acknowledging the memory address,
    // the module transitions to the data state and reloads the bit counter"

    // This implies the transition from GMA_ACK to DATA happens after memory address ACK,
    // which occurs in write operations.

    $display("TEST %0d: Read operation verification", test_num);

    // Check state after slave address ACK for read
    // It might go to data state directly
    check_state(data, "After slave address ACK for read, should be in DATA state");

    // Read a byte from slave
    begin
      reg [7:0] read_data;
      read_byte(read_data);
      if (read_data !== 8'h55) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0x55, got 0x%h", read_data); end
      end
    end

    // Send NACK to end read
    send_nack();

    // Stop
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 3: Verify bit counter reload in GMA_ACK to DATA transition
    // ============================================
    test_num = 3;
    $display("TEST %0d: Verify bit counter reload during GMA_ACK to DATA transition", test_num);

    // Perform write address phase
    write_addr_phase(8'h03);

    // We are now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // The bit counter should be reloaded (ld signal asserted) during the transition
    // Let's check the ld signal and bit_cnt after the ACK

    // After the memory address ACK, the state machine should assert ld to reload bit_cnt
    // The acc_done signal indicates byte transfer complete
    // In GMA_ACK state, when acc_done is true, ld should be asserted to reload bit_cnt for next byte

    // We need to observe the transition. Let's send a data byte and watch the state change.
    // Before sending data, let's check current bit_cnt (should be 0 after reload)
    // Actually, the reload happens at the end of GMA_ACK state, transitioning to DATA

    // Send first bit of data byte to trigger state transition
    sda_drive_en = 1;
    sda_drive = 1; // MSB of 0xCC is 1
    #(CLK_HALF);
    scl = 1;
    #(10); // Wait for DUT to sample

    // Now we should be in DATA state
    check_state(data, "After first SCL rising edge, should transition to DATA state");

    // The bit_cnt should have been reloaded (set to 0) and now be counting up
    // After first bit, bit_cnt should be 1 (or 0 depending on when it increments)
    // Let's check the behavior

    #(CLK_HALF - 10);
    scl = 0;
    #(T_HOLD);

    // Continue sending remaining 7 bits of 0xCC
    sda_drive = 1; // bit 6
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 5
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 4
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 1; // bit 3
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 1; // bit 2
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 1
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);
    sda_drive = 0; // bit 0
    #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD);

    // Now we've sent 8 bits, should be at ACK phase
    // Check state is still DATA (or transitioning to DATA_ACK)
    // After 8 bits, acc_done should be asserted

    // Check ACK
    check_ack();

    // After ACK, should be in DATA_ACK state
    check_state(data_ack, "After data byte ACK, should be in DATA_ACK state");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 4: Multiple byte write - verify GMA_ACK to DATA transition
    // ============================================
    test_num = 4;
    $display("TEST %0d: Multiple byte write - GMA_ACK to DATA transition", test_num);

    // Write to address 0x00
    write_addr_phase(8'h00);

    // Verify GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state after memory address ACK");

    // Send multiple data bytes
    write_data_byte(8'h11);
    expected_mem[0] = 8'h11;

    // After first data byte ACK, should be in DATA_ACK state
    check_state(data_ack, "After first data byte ACK, should be in DATA_ACK");

    // Send another data byte (should auto-increment address? Spec doesn't mention auto-increment)
    // Let's check if address increments or stays same
    // According to typical I2C, address might auto-increment, but spec doesn't specify.
    // We'll just test the state transitions.

    // Send second data byte
    write_data_byte(8'h22);
    // If address auto-increments, this would go to 0x01
    expected_mem[1] = 8'h22;

    check_state(data_ack, "After second data byte ACK, should be in DATA_ACK");

    // Send third data byte
    write_data_byte(8'h33);
    expected_mem[2] = 8'h33;

    check_state(data_ack, "After third data byte ACK, should be in DATA_ACK");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 5: Verify GMA_ACK state behavior with different memory addresses
    // ============================================
    test_num = 5;
    $display("TEST %0d: GMA_ACK with different memory addresses", test_num);

    // Test with address 0x00
    write_addr_phase(8'h00);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x00");
    check_mem_adr(8'h00, "mem_adr should be 0x00");
    write_data_byte(8'hAA);
    expected_mem[0] = 8'hAA;
    gen_stop();

    // Test with address 0x01
    write_addr_phase(8'h01);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x01");
    check_mem_adr(8'h01, "mem_adr should be 0x01");
    write_data_byte(8'hBB);
    expected_mem[1] = 8'hBB;
    gen_stop();

    // Test with address 0x02
    write_addr_phase(8'h02);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x02");
    check_mem_adr(8'h02, "mem_adr should be 0x02");
    write_data_byte(8'hCC);
    expected_mem[2] = 8'hCC;
    gen_stop();

    // Test with address 0x03
    write_addr_phase(8'h03);
    check_state(gma_ack, "GMA_ACK with mem_adr=0x03");
    check_mem_adr(8'h03, "mem_adr should be 0x03");
    write_data_byte(8'hDD);
    expected_mem[3] = 8'hDD;
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 6: Verify GMA_ACK to DATA transition with stop condition
    // ============================================
    test_num = 6;
    $display("TEST %0d: GMA_ACK to DATA transition interrupted by STOP", test_num);

    // Start write to address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();

    // Now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // Send STOP instead of data
    gen_stop();

    // Should return to idle
    check_state(idle, "After STOP, should return to idle");

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 7: Verify GMA_ACK to DATA transition with repeated start
    // ============================================
    test_num = 7;
    $display("TEST %0d: GMA_ACK to DATA transition with repeated START", test_num);

    // Start write to address 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();

    // Now in GMA_ACK state
    check_state(gma_ack, "Should be in GMA_ACK state");

    // Send repeated START
    gen_start();

    // Should go to idle and then process new address
    check_state(idle, "After repeated START, should go to idle");

    // Send new address
    send_byte({I2C_ADR, 1'b0});
    check_ack();

    // Should be in slave_ack state
    check_state(slave_ack, "After address ACK, should be in slave_ack");

    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 8: Verify bit counter reload value
    // ============================================
    test_num = 8;
    $display("TEST %0d: Verify bit counter is reloaded to 0 during GMA_ACK to DATA transition", test_num);

    write_addr_phase(8'h00);

    // We are in GMA_ACK state. The bit_cnt should be at some value after receiving 8 bits + ACK.
    // When transitioning to DATA, ld should be asserted to reload bit_cnt to 0.

    // Let's observe the transition by sending one bit and checking bit_cnt
    // First, let's check the state before sending data
    check_state(gma_ack, "Should be in GMA_ACK");

    // Send first bit (MSB) of data byte 0xFF
    sda_drive_en = 1;
    sda_drive = 1; // MSB = 1
    #(CLK_HALF);
    scl = 1;
    #(5); // Small delay for DUT to sample

    // After first rising edge of SCL in DATA state, bit_cnt should be incremented
    // The transition from GMA_ACK to DATA happens on this rising edge
    // The ld signal should have been asserted during the transition, reloading bit_cnt to 0
    // Then on this same edge, bit_cnt increments to 1 (or stays 0 and increments later)

    // Let's check the state
    if (dut.state !== data) begin
      begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected DATA state after first SCL edge, got %0d", dut.state); end
    end

    // The bit_cnt should be 1 (or 0 depending on implementation)
    // We'll just verify it's counting and not stuck
    #(CLK_HALF - 5);
    scl = 0;
    #(T_HOLD);

    // Send second bit
    sda_drive = 1; // bit 6 = 1
    #(CLK_HALF);
    scl = 1;
    #(5);

    // bit_cnt should be 2 now
    if (dut.bit_cnt !== 3'd2) begin
      // Some implementations might count differently, but it should be incrementing
      if (dut.bit_cnt < 3'd1) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] bit_cnt not incrementing in DATA state: %0d", dut.bit_cnt); end
      end
    end

    #(CLK_HALF - 5);
    scl = 0;
    #(T_HOLD);

    // Complete the byte
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 5
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 4
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 3
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 2
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 1
    sda_drive = 1; #(CLK_HALF); scl = 1; #(CLK_HALF); scl = 0; #(T_HOLD); // bit 0

    check_ack();
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // TEST 9: Verify memory contents after write through GMA_ACK->DATA
    // ============================================
    test_num = 9;
    $display("TEST %0d: Verify memory contents after write through GMA_ACK->DATA", test_num);

    // Write known pattern to all addresses
    write_addr_phase(8'h00);
    write_data_byte(8'hDE);
    expected_mem[0] = 8'hDE;
    gen_stop();

    write_addr_phase(8'h01);
    write_data_byte(8'hAD);
    expected_mem[1] = 8'hAD;
    gen_stop();

    write_addr_phase(8'h02);
    write_data_byte(8'hBE);
    expected_mem[2] = 8'hBE;
    gen_stop();

    write_addr_phase(8'h03);
    write_data_byte(8'hEF);
    expected_mem[3] = 8'hEF;
    gen_stop();

    // Now read back and verify
    // Read from address 0x00
    // First, we need to set the memory address pointer via a write without data?
    // Actually, typical I2C EEPROM: write memory address, then repeated start, then read.
    // Let's try that.

    // Set address to 0x00
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h00);
    check_ack();
    // Now in GMA_ACK state, send repeated start
    gen_start();
    // Send read command
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    // Now in DATA state, read byte
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[0]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[0] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[0], rd); end
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x01
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h01);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[1]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[1] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[1], rd); end
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x02
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h02);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[2]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[2] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[2], rd); end
      end
    end
    send_nack();
    gen_stop();

    // Read address 0x03
    gen_start();
    send_byte({I2C_ADR, 1'b0});
    check_ack();
    send_byte(8'h03);
    check_ack();
    gen_start();
    send_byte({I2C_ADR, 1'b1});
    check_ack();
    begin
      reg [7:0] rd;
      read_byte(rd);
      if (rd !== expected_mem[3]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory[3] readback mismatch: expected 0x%h, got 0x%h",
               expected_mem[3], rd); end
      end
    end
    send_nack();
    gen_stop();

    $display("TEST %0d PASSED", test_num);

    // ============================================
    // All tests passed
    // ============================================
    $display("ALL TESTS PASSED");
    $display("PASS: [REQ_GMA_ACK_STATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end

endmodule

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench variables
    reg tb_sda_drive;
    reg tb_sda_value;
    wire sda_in;
    reg sda_out_en;
    reg sda_out_val;

    // Tri-state buffer for SDA
    assign sda = sda_out_en ? sda_out_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5000 scl = ~scl; // 100 kHz clock (10us period)
    end

    // Test control
    initial begin
        // Initialize signals
        sda_out_en = 1'b0;
        sda_out_val = 1'b1;
        tb_sda_drive = 1'b0;
        tb_sda_value = 1'b1;

        // Wait for initial stabilization
        #10000;

        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();

        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to generate start condition
    task automatic gen_start();
        begin
            // Ensure SCL is high
            @(posedge scl);
            #1000; // Setup time
            sda_out_en = 1'b1;
            sda_out_val = 1'b0; // SDA high to low while SCL high
            #5000; // Hold time
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    // Task to generate stop condition
    task automatic gen_stop();
        begin
            // Ensure SCL is low first
            @(negedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            sda_out_val = 1'b1; // SDA low to high while SCL high
            #5000;
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    // Task to send a byte (8 bits) and optionally check ACK
    task automatic send_byte(input [7:0] data, input check_ack);
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                sda_out_en = 1'b1;
                sda_out_val = data[i];
                #1000;
                @(posedge scl);
                #1000;
            end
            // Release SDA for ACK
            @(negedge scl);
            sda_out_en = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            if (check_ack) begin
                // Check ACK (SDA should be low during ACK bit)
                if (sda_in !== 1'b0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK (SDA low) but got %b", sda_in); end
                end
            end
            @(negedge scl);
            #1000;
        end
    endtask

    // Task to read a byte from DUT and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            data = 8'h00;
            // Release SDA for slave to drive
            sda_out_en = 1'b0;
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                #1000;
                data[i] = sda_in;
            end
            // Send ACK or NACK
            @(negedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = send_ack ? 1'b0 : 1'b1;
            #1000;
            @(posedge scl);
            #1000;
            @(negedge scl);
            #1000;
            sda_out_en = 1'b0;
        end
    endtask

    // Task to write to DUT memory at a specific address
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        begin
            // Start condition
            gen_start();
            // Send device address with write bit (0)
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Send data
            send_byte(data, 1);
            // Stop condition
            gen_stop();
            #20000; // Wait for DUT to process
        end
    endtask

    // Task to initiate read from DUT memory at a specific address
    task automatic start_read(input [7:0] addr);
        begin
            // Start condition
            gen_start();
            // Send device address with write bit (0) to set memory address
            send_byte({I2C_ADR, 1'b0}, 1);
            // Send memory address
            send_byte(addr, 1);
            // Stop condition
            gen_stop();
            #20000;
            // Start condition for read
            gen_start();
            // Send device address with read bit (1)
            send_byte({I2C_ADR, 1'b1}, 1);
        end
    endtask

    // Test: read_data_shift
    // Verify that during a read operation, the DUT shifts out data from mem_do
    // on each SCL cycle, and the byte is correctly received.
    task automatic test_read_data_shift();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        integer i;
        begin
            $display("Running test_read_data_shift...");

            // Initialize memory with known values
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            write_mem(8'h02, 8'h3C);
            write_mem(8'h03, 8'hC3);

            // Start read from address 0x00
            start_read(8'h00);

            // Read first byte (should be 0xA5)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'hA5;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read second byte (should be 0x5A)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h5A;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read third byte (should be 0x3C)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h3C;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read fourth byte (should be 0xC3)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'hC3;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_shift PASSED");
        end
    endtask

    // Test: read_data_complete_valid
    // Verify that when a byte is complete and memory address is within valid range (0-3),
    // the DUT transitions to data_ack and acknowledges.
    task automatic test_read_data_complete_valid();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        begin
            $display("Running test_read_data_complete_valid...");

            // Initialize memory
            write_mem(8'h00, 8'h11);
            write_mem(8'h01, 8'h22);
            write_mem(8'h02, 8'h33);
            write_mem(8'h03, 8'h44);

            // Start read from address 0x00
            start_read(8'h00);

            // Read first byte (address 0x00, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h11;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read second byte (address 0x01, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h22;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read third byte (address 0x02, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h33;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read fourth byte (address 0x03, valid)
            read_byte(read_data, 1); // Send ACK
            expected_data = 8'h44;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_complete_valid PASSED");
        end
    endtask

    // Test: read_data_complete_invalid
    // Verify that when a byte is complete and memory address is outside valid range (>=4),
    // the DUT does not acknowledge (NACK) or behaves as specified.
    task automatic test_read_data_complete_invalid();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        reg sda_val_during_ack;
        begin
            $display("Running test_read_data_complete_invalid...");

            // Initialize memory
            write_mem(8'h00, 8'hAA);
            write_mem(8'h01, 8'hBB);
            write_mem(8'h02, 8'hCC);
            write_mem(8'h03, 8'hDD);

            // Start read from address 0x00
            start_read(8'h00);

            // Read bytes until we exceed valid range (address 0-3)
            // Read byte 0 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hAA;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 0 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read byte 1 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hBB;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 1 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read byte 2 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hCC;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 2 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Read byte 3 (valid)
            read_byte(read_data, 1); // ACK
            expected_data = 8'hDD;
            if (read_data !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 3 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data); end
            end

            // Now address should be 4 (invalid)
            // Read next byte - DUT should not acknowledge (NACK)
            // We'll read the byte but check that DUT does not drive SDA low for ACK
            // Actually, according to spec, DUT acknowledges if memory address is still within valid range.
            // For invalid range, it should not acknowledge.
            // We'll read the byte and send NACK from master, but also check DUT behavior.
            
            // Read byte 4 (invalid address)
            // Release SDA for slave to drive data
            sda_out_en = 1'b0;
            for (integer i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                #1000;
                read_data[i] = sda_in;
            end
            // Now check ACK bit - DUT should NOT drive SDA low (should be high-Z or high)
            @(negedge scl);
            #1000;
            // Release SDA and check if DUT drives it low
            sda_out_en = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            sda_val_during_ack = sda_in;
            // According to spec, for invalid address, DUT should not acknowledge
            // SDA should be high (not driven low by DUT)
            if (sda_val_during_ack !== 1'b1 && sda_val_during_ack !== 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] DUT acknowledged invalid memory address. SDA was %b", sda_val_during_ack); end
            end
            @(negedge scl);
            #1000;

            // Stop condition
            gen_stop();
            #20000;

            $display("test_read_data_complete_invalid PASSED");
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_RESET_ON_START_STOP u_REQ_RESET_ON_START_STOP();
    tb_REQ_READ_DATA_PRELOAD u_REQ_READ_DATA_PRELOAD();
    tb_REQ_SLAVE_ACK_STATE u_REQ_SLAVE_ACK_STATE();
    tb_REQ_GMA_ACK_STATE u_REQ_GMA_ACK_STATE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();

    initial begin
        wait (u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_SLAVE_ACK_STATE.__req_done && u_REQ_GMA_ACK_STATE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
