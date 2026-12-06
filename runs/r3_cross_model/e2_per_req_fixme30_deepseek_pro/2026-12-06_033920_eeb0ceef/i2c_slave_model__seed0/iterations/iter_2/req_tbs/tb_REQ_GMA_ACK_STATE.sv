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
    reg sda_drive_en;
    reg sda_drive_val;
    wire sda_in;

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

    // Task: Send one byte on I2C bus (MSB first) and check for slave ACK
    task automatic i2c_send_byte(input [7:0] data);
        integer i;
        reg ack_bit;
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
            // Sample ACK bit while SCL is high
            #(CLK_HALF / 4);
            ack_bit = sda_in;
            #(CLK_HALF * 3 / 4);
            scl = 0;
            #(CLK_HALF / 2);
            // Verify slave acknowledged (pulled SDA low)
            if (ack_bit !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not acknowledge byte 0x%02X (ACK bit = %b)", data, ack_bit);
            end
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

    // Task: Initialize the testbench
    task automatic init;
        begin
            scl = 0;
            sda_drive_en = 0;
            sda_drive_val = 1;
            #(CLK_HALF * 4);
        end
    endtask

    // Task: Check state and bit counter after gma_ack transition
    task automatic check_gma_ack_transition(input string test_phase);
        begin
            // Wait for state to settle after ACK
            #(CLK_HALF);

            // Check state transition: should be in data state
            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s: After memory address ACK, expected state data (3'b100), got %b",
                       test_phase, dut_state);
            end

            // Check that bit counter is reloaded
            // After acc_done triggers ld, bit_cnt should be reset to initial value
            // The DUT loads bit_cnt with 3'b111 (7) at the start of each byte transfer
            if (dut_bit_cnt !== 3'b111) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s: After memory address ACK, bit counter not reloaded. Expected 7, got %d",
                       test_phase, dut_bit_cnt);
            end

            $display("  [%s] State after gma_ack: %b (expected data=3'b100)", test_phase, dut_state);
            $display("  [%s] Bit counter after gma_ack: %d (expected 7)", test_phase, dut_bit_cnt);
        end
    endtask

    // Task: Check state and bit counter after data byte ACK
    task automatic check_data_ack_transition(input string test_phase);
        begin
            #(CLK_HALF);

            // After data byte ACK, DUT should remain in data state for next byte
            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s: After data byte ACK, expected state data (3'b100), got %b",
                       test_phase, dut_state);
            end

            // Check bit counter reloaded again
            if (dut_bit_cnt !== 3'b111) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] %s: After data byte ACK, bit counter not reloaded. Expected 7, got %d",
                       test_phase, dut_bit_cnt);
            end

            $display("  [%s] State after data ACK: %b (expected data=3'b100)", test_phase, dut_state);
            $display("  [%s] Bit counter after data ACK: %d (expected 7)", test_phase, dut_bit_cnt);
        end
    endtask

    // Main test sequence
    initial begin
        reg [7:0] read_data;
        reg [7:0] mem_addr;
        reg [7:0] write_data;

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

        // Step 3: Send memory address byte and verify gma_ack -> data transition
        mem_addr = 8'h02; // Use address 2 for testing
        i2c_send_byte(mem_addr);
        check_gma_ack_transition("write_addr_02");

        // Step 4: Send first data byte (write operation) and verify data_ack -> data transition
        write_data = 8'hAA;
        i2c_send_byte(write_data);
        check_data_ack_transition("first_data_byte");

        // Step 5: Send second data byte and verify data_ack -> data transition
        write_data = 8'h55;
        i2c_send_byte(write_data);
        check_data_ack_transition("second_data_byte");

        // Step 6: Generate stop condition and verify return to idle
        i2c_stop();
        #(CLK_HALF);
        if (dut_state !== idle) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After stop condition, expected state idle (3'b000), got %b", dut_state);
        end

        // ============================================
        // Additional test: Verify gma_ack to data transition for read operation
        // This test writes known data to memory, then reads it back
        // ============================================

        $display("=== Test: gma_ack_active with read operation ===");

        // First, write known data to memory address 0 using a complete write transaction
        // Write transaction: START + ADDR(W) + MEM_ADDR + DATA + STOP
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0}); // Write operation
        i2c_send_byte(8'h00);           // Memory address 0
        i2c_send_byte(8'hDE);           // Data byte to write
        i2c_stop();

        // Wait for stop to be processed
        #(CLK_HALF * 4);

        // Now perform a read operation from memory address 0
        // Read transaction: START + ADDR(W) + MEM_ADDR + STOP + START + ADDR(R) + READ_DATA + NACK + STOP
        // The write phase sets the internal memory address pointer.
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0}); // Write operation (to set memory address)
        i2c_send_byte(8'h00);           // Memory address 0

        // After memory address ACK, check state is data and bit counter reloaded
        check_gma_ack_transition("read_setup_addr_00");

        // End the write phase with a stop (or repeated start)
        i2c_stop();
        #(CLK_HALF * 4);

        // Now issue a read transaction to the same device
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b1}); // Read operation

        // After address ACK for read, DUT should be in data state with bit counter reloaded
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read: After read address ACK, expected state data (3'b100), got %b", dut_state);
        end
        if (dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read: After read address ACK, bit counter not reloaded. Expected 7, got %d", dut_bit_cnt);
        end

        // Read the data byte and send NACK to end read
        i2c_read_byte(read_data, 0); // send_ack=0 means NACK (master sends 1)
        if (read_data !== 8'hDE) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch. Expected 8'hDE, got 8'h%02X", read_data);
        end

        i2c_stop();

        #(CLK_HALF);
        if (dut_state !== idle) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After read stop, expected state idle (3'b000), got %b", dut_state);
        end

        // ============================================
        // Additional test: Write to multiple addresses and verify gma_ack transitions
        // ============================================

        $display("=== Test: gma_ack_active with multiple addresses ===");

        // Write to address 1
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0});
        i2c_send_byte(8'h01);
        check_gma_ack_transition("multi_addr_01");
        i2c_send_byte(8'hAB);
        check_data_ack_transition("multi_addr_01_data");
        i2c_stop();

        #(CLK_HALF * 4);

        // Write to address 3
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0});
        i2c_send_byte(8'h03);
        check_gma_ack_transition("multi_addr_03");
        i2c_send_byte(8'hCD);
        check_data_ack_transition("multi_addr_03_data");
        i2c_stop();

        #(CLK_HALF * 4);

        // Read back from address 1 to verify data integrity
        // Set memory address pointer to 1 via write phase
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b0});
        i2c_send_byte(8'h01);
        check_gma_ack_transition("readback_addr_01_setup");
        i2c_stop();
        #(CLK_HALF * 4);

        // Now read from the device
        i2c_start();
        i2c_send_byte({I2C_ADR, 1'b1});
        #(CLK_HALF);
        if (dut_state !== data) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Readback addr 01: After read address ACK, expected state data, got %b", dut_state);
        end
        if (dut_bit_cnt !== 3'b111) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Readback addr 01: After read address ACK, bit counter not reloaded. Expected 7, got %d", dut_bit_cnt);
        end
        i2c_read_byte(read_data, 0);
        if (read_data !== 8'hAB) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Readback addr 01 data mismatch. Expected 8'hAB, got 8'h%02X", read_data);
        end
        i2c_stop();

        #(CLK_HALF);
        if (dut_state !== idle) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] After readback stop, expected state idle, got %b", dut_state);
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #2000000; // 2ms timeout
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Simulation timeout - tests did not complete");
    end

endmodule
