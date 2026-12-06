// Testbench for REQ_GMA_ACK_STATE
// Verifies that after acknowledging the memory address, the module
// transitions to the data state and reloads the bit counter.

`timescale 1ns / 1ps

module tb_REQ_GMA_ACK_STATE;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam idle        = 3'b000;
    localparam slave_ack   = 3'b001;
    localparam get_mem_adr = 3'b010;
    localparam gma_ack     = 3'b011;
    localparam data        = 3'b100;
    localparam data_ack    = 3'b101;

    // Testbench signals
    reg scl;
    wire sda;

    // Pull-up control for sda
    reg sda_pullup;
    reg sda_drive_en;
    reg sda_drive_val;
    wire sda_in;
    wire sda_out;

    assign sda = sda_drive_en ? sda_drive_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_HALF = 500; // 500ns half period -> 1MHz I2C clock

    // Internal DUT state access via hierarchical paths (for verification only)
    // These are used to check internal state machine and bit counter
    wire [2:0] dut_state;
    wire [2:0] dut_bit_cnt;
    wire [7:0] dut_sr;
    wire dut_rw;
    wire [7:0] dut_mem_adr;
    wire [7:0] dut_mem_do;
    wire dut_acc_done;
    wire dut_ld;
    wire dut_sda_o;
    wire dut_my_adr;
    wire dut_i2c_reset;

    // Hierarchical access to DUT internals
    assign dut_state = dut.state;
    assign dut_bit_cnt = dut.bit_cnt;
    assign dut_sr = dut.sr;
    assign dut_rw = dut.rw;
    assign dut_mem_adr = dut.mem_adr;
    assign dut_mem_do = dut.mem_do;
    assign dut_acc_done = dut.acc_done;
    assign dut_ld = dut.ld;
    assign dut_sda_o = dut.sda_o;
    assign dut_my_adr = dut.my_adr;
    assign dut_i2c_reset = dut.i2c_reset;

    // Task: Generate I2C start condition
    task automatic i2c_start;
        begin
            sda_drive_en = 1;
            sda_drive_val = 1;
            scl = 1;
            #(CLK_HALF);
            sda_drive_val = 0; // SDA goes low while SCL is high
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Generate I2C stop condition
    task automatic i2c_stop;
        begin
            sda_drive_en = 1;
            sda_drive_val = 0;
            scl = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF / 2);
            sda_drive_val = 1; // SDA goes high while SCL is high
            #(CLK_HALF / 2);
            scl = 0;
            sda_drive_en = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Send one byte on I2C bus (MSB first)
    task automatic i2c_send_byte(input [7:0] data);
        integer i;
        begin
            sda_drive_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drive_val = data[i];
                #(CLK_HALF / 2);
                scl = 1;
                #(CLK_HALF);
                scl = 0;
                #(CLK_HALF / 2);
            end
            // Release SDA for ACK
            sda_drive_en = 0;
            #(CLK_HALF / 2);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF / 2);
        end
    endtask

    // Task: Read one byte from I2C bus (MSB first) and send ACK/NACK
    task automatic i2c_read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            sda_drive_en = 0; // Release SDA for slave to drive
            data = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_HALF / 2);
                scl = 1;
                #(CLK_HALF / 4);
                data[i] = sda_in;
                #(CLK_HALF * 3 / 4);
                scl = 0;
                #(CLK_HALF / 2);
            end
            // Send ACK/NACK
            sda_drive_en = 1;
            sda_drive_val = send_ack ? 1'b0 : 1'b1;
            #(CLK_HALF / 2);
            scl = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF / 2);
            sda_drive_en = 0;
        end
    endtask

    // Task: Wait for SDA to be released by slave (go high due to pull-up)
    task automatic wait_sda_release;
        begin
            sda_drive_en = 0;
            // Wait a bit for slave to release
            #(CLK_HALF);
        end
    endtask

    // Task: Initialize the testbench
    task automatic init;
        begin
            scl = 0;
            sda_drive_en = 0;
            sda_drive_val = 1;
            sda_pullup = 1;
            #(CLK_HALF * 4);
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg [7:0] mem_addr;
        reg [7:0] write_data;
        integer i;

        init();

        // ============================================
        // Test: gma_ack_active - Verify transition from gma_ack to data state
        // and that bit counter is reloaded for next byte transfer
        // ============================================

        $display("=== Test: gma_ack_active ===");

        // Step 1: Generate start condition
        i2c_start();

        // Step 2: Send device address + write bit (0)
        // I2C_ADR = 7'b001_0000, so address byte = {I2C_ADR, 1'b0} = 8'b0010_0000 = 8'h20
        i2c_send_byte({I2C_ADR, 1'b0});

        // After address ACK, DUT should be in get_mem_adr state
        #(CLK_HALF);
        if (dut_state !== get_mem_adr) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After address ACK, expected state get_mem_adr (3'b010), got %b", dut_state);
        end

        // Step 3: Send memory address byte
        mem_addr = 8'h02; // Use address 2 for testing
        i2c_send_byte(mem_addr);

        // After memory address ACK, DUT should transition to data state
        // and bit counter should be reloaded (ld asserted, bit_cnt reset)
        #(CLK_HALF);

        // Check state transition: gma_ack -> data
        // The DUT goes through gma_ack state briefly, then to data state
        // We need to check that after the ACK bit, state becomes data
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After memory address ACK, expected state data (3'b100), got %b", dut_state);
        end

        // Check that bit counter is reloaded (should be 0 or 7 depending on implementation)
        // The specification says "reloads the bit counter for the next byte transfer"
        // In the DUT, bit_cnt is typically reset to 0 or loaded with 7
        // We check that bit_cnt is not stuck at the previous value
        // After a byte transfer, acc_done triggers ld which reloads bit_cnt
        // Let's verify bit_cnt is in a valid initial state for next byte
        if (dut_bit_cnt !== 3'b000 && dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After memory address ACK, bit counter not reloaded. Expected 0 or 7, got %d", dut_bit_cnt);
        end

        $display("  State after gma_ack: %b (expected data=3'b100)", dut_state);
        $display("  Bit counter after gma_ack: %d", dut_bit_cnt);

        // Step 4: Send first data byte (write operation)
        write_data = 8'hAA;
        i2c_send_byte(write_data);

        // After data byte ACK, DUT should remain in data state for next byte
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After first data byte ACK, expected state data (3'b100), got %b", dut_state);
        end

        // Check bit counter reloaded again
        if (dut_bit_cnt !== 3'b000 && dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After first data byte ACK, bit counter not reloaded. Expected 0 or 7, got %d", dut_bit_cnt);
        end

        // Step 5: Send second data byte
        write_data = 8'h55;
        i2c_send_byte(write_data);

        // After second data byte ACK, DUT should still be in data state
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After second data byte ACK, expected state data (3'b100), got %b", dut_state);
        end

        // Check bit counter reloaded again
        if (dut_bit_cnt !== 3'b000 && dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After second data byte ACK, bit counter not reloaded. Expected 0 or 7, got %d", dut_bit_cnt);
        end

        // Step 6: Generate stop condition
        i2c_stop();

        // After stop, DUT should return to idle
        #(CLK_HALF);
        if (dut_state !== idle) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After stop condition, expected state idle (3'b000), got %b", dut_state);
        end

        // ============================================
        // Additional test: Verify gma_ack to data transition for read operation
        // ============================================

        $display("=== Test: gma_ack_active with read operation ===");

        // First, write some data to memory address 0
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0}); // Write operation
        i2c_send_byte(8'h00);           // Memory address 0
        i2c_send_byte(8'hDE);           // Data byte
        i2c_stop();

        #(CLK_HALF * 4);

        // Now perform a read operation
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0}); // Write operation (to set memory address)
        i2c_send_byte(8'h00);           // Memory address 0

        // After memory address ACK, check state is data and bit counter reloaded
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read setup: After memory address ACK, expected state data (3'b100), got %b", dut_state);
        end
        if (dut_bit_cnt !== 3'b000 && dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read setup: After memory address ACK, bit counter not reloaded. Expected 0 or 7, got %d", dut_bit_cnt);
        end

        // Generate repeated start for read
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b1}); // Read operation

        // After address ACK for read, DUT should be in data state
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read: After read address ACK, expected state data (3'b100), got %b", dut_state);
        end
        if (dut_bit_cnt !== 3'b000 && dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read: After read address ACK, bit counter not reloaded. Expected 0 or 7, got %d", dut_bit_cnt);
        end

        // Read the data byte
        i2c_read_byte(read_data, 1); // Send NACK (1) to end read
        if (read_data !== 8'hDE) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch. Expected 8'hDE, got 8'h%02X", read_data);
        end

        i2c_stop();

        #(CLK_HALF);
        if (dut_state !== idle) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After read stop, expected state idle (3'b000), got %b", dut_state);
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000; // 1ms timeout
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Simulation timeout - tests did not complete");
    end

endmodule
