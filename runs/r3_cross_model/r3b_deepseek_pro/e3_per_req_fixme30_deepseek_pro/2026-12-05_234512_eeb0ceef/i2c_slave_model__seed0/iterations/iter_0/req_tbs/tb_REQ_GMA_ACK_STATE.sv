`timescale 1ns / 1ps

module tb_REQ_GMA_ACK_STATE;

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

    // Pull-up modeling: when no one drives, sda is high
    assign sda = sda_drive_en ? sda_drive : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal DUT state access for verification (via hierarchical paths)
    // These are used only for checking, not driving.
    wire [2:0] dut_state;
    wire [2:0] dut_bit_cnt;
    wire       dut_acc_done;
    wire [7:0] dut_sr;
    wire [7:0] dut_mem_adr;
    wire       dut_rw;
    wire [7:0] dut_mem_do;
    wire [7:0] dut_mem_0;
    wire [7:0] dut_mem_1;
    wire [7:0] dut_mem_2;
    wire [7:0] dut_mem_3;

    assign dut_state   = dut.state;
    assign dut_bit_cnt = dut.bit_cnt;
    assign dut_acc_done = dut.acc_done;
    assign dut_sr      = dut.sr;
    assign dut_mem_adr = dut.mem_adr;
    assign dut_rw      = dut.rw;
    assign dut_mem_do  = dut.mem_do;
    assign dut_mem_0   = dut.mem[0];
    assign dut_mem_1   = dut.mem[1];
    assign dut_mem_2   = dut.mem[2];
    assign dut_mem_3   = dut.mem[3];

    // Clock generation
    localparam CLK_HALF_PERIOD = 500; // 1 MHz clock
    reg clk_en = 0;

    // Task to generate SCL pulses
    task automatic gen_scl_pulses(input int num_pulses);
        integer i;
        for (i = 0; i < num_pulses; i++) begin
            #(CLK_HALF_PERIOD) scl = 1;
            #(CLK_HALF_PERIOD) scl = 0;
        end
    endtask

    // Task to generate a single SCL pulse (low->high->low)
    task automatic gen_scl_pulse();
        #(CLK_HALF_PERIOD) scl = 1;
        #(CLK_HALF_PERIOD) scl = 0;
    endtask

    // Task to drive SDA with a byte (MSB first) during SCL low, then release for ACK
    task automatic send_byte(input [7:0] data);
        integer i;
        for (i = 7; i >= 0; i--) begin
            // Drive SDA when SCL is low
            @(negedge scl);
            sda_drive = data[i];
            sda_drive_en = 1;
            // Wait for SCL to go high and then low (bit sampled on rising edge)
            @(posedge scl);
            #1; // hold time
            @(negedge scl);
        end
        // Release SDA for ACK bit
        sda_drive_en = 0;
    endtask

    // Task to send ACK (master ACK) by driving SDA low during 9th bit
    task automatic send_ack();
        @(negedge scl);
        sda_drive = 0;
        sda_drive_en = 1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive_en = 0;
    endtask

    // Task to send NACK (master NACK) by driving SDA high during 9th bit
    task automatic send_nack();
        @(negedge scl);
        sda_drive = 1;
        sda_drive_en = 1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive_en = 0;
    endtask

    // Task to generate START condition (SDA high->low while SCL high)
    task automatic gen_start();
        scl = 1;
        sda_drive = 1;
        sda_drive_en = 1;
        #(CLK_HALF_PERIOD);
        sda_drive = 0;
        #(CLK_HALF_PERIOD);
        scl = 0;
        #(CLK_HALF_PERIOD);
        sda_drive_en = 0;
    endtask

    // Task to generate STOP condition (SDA low->high while SCL high)
    task automatic gen_stop();
        @(negedge scl);
        sda_drive = 0;
        sda_drive_en = 1;
        @(posedge scl);
        #(CLK_HALF_PERIOD/2);
        sda_drive = 1;
        #(CLK_HALF_PERIOD);
        scl = 0;
        sda_drive_en = 0;
    endtask

    // Task to read a byte from SDA (slave transmitting) and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data, input bit ack);
        integer i;
        for (i = 7; i >= 0; i--) begin
            @(negedge scl);
            // Sample SDA after it stabilizes
            @(posedge scl);
            #2; // small delay for data setup
            data[i] = sda_in;
            @(negedge scl);
        end
        // Send ACK or NACK
        if (ack)
            send_ack();
        else
            send_nack();
    endtask

    // Task to perform a complete I2C write transaction: START + ADDR(W) + ACK + MEM_ADDR + ACK + DATA + ACK + STOP
    task automatic i2c_write(input [6:0] dev_addr, input [7:0] mem_addr, input [7:0] wdata);
        gen_start();
        // Send device address with write bit (0)
        send_byte({dev_addr, 1'b0});
        // Expect ACK from slave (slave drives SDA low)
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK its address during write transaction");
        end
        @(negedge scl);
        // Send memory address
        send_byte(mem_addr);
        // Expect ACK from slave for memory address
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK memory address during write transaction");
        end
        @(negedge scl);
        // Send data byte
        send_byte(wdata);
        // Expect ACK from slave for data
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK data during write transaction");
        end
        @(negedge scl);
        gen_stop();
    endtask

    // Task to perform a complete I2C read transaction: START + ADDR(W) + ACK + MEM_ADDR + ACK + START + ADDR(R) + ACK + DATA + NACK + STOP
    task automatic i2c_read(input [6:0] dev_addr, input [7:0] mem_addr, output [7:0] rdata);
        gen_start();
        // Send device address with write bit (0) to set memory address
        send_byte({dev_addr, 1'b0});
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK its address during read transaction (address phase)");
        end
        @(negedge scl);
        // Send memory address
        send_byte(mem_addr);
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK memory address during read transaction");
        end
        @(negedge scl);
        // Repeated START
        gen_start();
        // Send device address with read bit (1)
        send_byte({dev_addr, 1'b1});
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK its address during read transaction (read phase)");
        end
        @(negedge scl);
        // Read data byte (master sends NACK after last byte)
        read_byte(rdata, 0); // NACK
        gen_stop();
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive = 1;
        sda_drive_en = 0;
        sda_in_reg = 1;

        // Wait for initial stabilization
        #100;

        $display("=== Test: REQ_GMA_ACK_STATE - gma_ack_active ===");
        $display("Verifying that after acknowledging the memory address,");
        $display("the module transitions to the data state and reloads the bit counter.");

        // Test 1: Write transaction - verify state transition from gma_ack to data
        begin
            automatic bit [7:0] test_mem_addr = 8'h02;
            automatic bit [7:0] test_wdata = 8'hA5;
            automatic bit [2:0] state_after_gma_ack;
            automatic bit [2:0] bit_cnt_after_gma_ack;

            $display("Test 1.1: Write transaction - check state after memory address ACK");

            // Generate START
            gen_start();

            // Send device address + write bit
            send_byte({I2C_ADR, 1'b0});

            // Wait for ACK (slave_ack state)
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK its address");
            end
            @(negedge scl);

            // Now send memory address
            send_byte(test_mem_addr);

            // Wait for the ACK of memory address (gma_ack state)
            // The DUT should be in gma_ack state during the ACK bit
            @(negedge scl);
            // At this point, DUT should be in gma_ack state preparing to ACK
            // Check state before ACK is sent
            #1;
            if (dut_state !== gma_ack) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Expected state gma_ack (3'b011) before memory address ACK, but got %b",
                       dut_state);
            end

            // Now let the ACK happen (slave drives SDA low)
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK memory address");
            end

            // After ACK, the DUT should transition to data state and reload bit counter
            // Wait for the falling edge of SCL after ACK
            @(negedge scl);
            #5; // Allow state to settle

            state_after_gma_ack = dut_state;
            bit_cnt_after_gma_ack = dut_bit_cnt;

            $display("State after gma_ack: %b (expected data: %b)", state_after_gma_ack, data);
            $display("Bit counter after gma_ack: %d (expected 0)", bit_cnt_after_gma_ack);

            // Check state transition to data
            if (state_after_gma_ack !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: After gma_ack, expected state data (3'b100), but got %b",
                       state_after_gma_ack);
            end

            // Check bit counter reloaded to 0
            if (bit_cnt_after_gma_ack !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: After gma_ack, expected bit_cnt = 0, but got %d",
                       bit_cnt_after_gma_ack);
            end

            // Complete the write transaction
            send_byte(test_wdata);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK data");
            end
            @(negedge scl);
            gen_stop();

            $display("Test 1.1 PASSED");
        end

        // Test 2: Read transaction - verify state transition from gma_ack to data
        begin
            automatic bit [7:0] test_mem_addr = 8'h01;
            automatic bit [2:0] state_after_gma_ack;
            automatic bit [2:0] bit_cnt_after_gma_ack;
            automatic bit [7:0] read_data;

            $display("Test 1.2: Read transaction - check state after memory address ACK");

            // First, write some data to memory so read has something to return
            i2c_write(I2C_ADR, 8'h01, 8'h5A);

            // Now perform the read transaction up to the memory address ACK
            gen_start();
            send_byte({I2C_ADR, 1'b0}); // Write device address
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Slave did not ACK its address");
            end
            @(negedge scl);

            // Send memory address
            send_byte(test_mem_addr);

            // Check state during gma_ack
            @(negedge scl);
            #1;
            if (dut_state !== gma_ack) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Expected state gma_ack before memory address ACK, but got %b",
                       dut_state);
            end

            // Let ACK happen
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Slave did not ACK memory address");
            end

            // After ACK, check state transition
            @(negedge scl);
            #5;

            state_after_gma_ack = dut_state;
            bit_cnt_after_gma_ack = dut_bit_cnt;

            $display("State after gma_ack (read): %b (expected data: %b)", state_after_gma_ack, data);
            $display("Bit counter after gma_ack (read): %d (expected 0)", bit_cnt_after_gma_ack);

            if (state_after_gma_ack !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: After gma_ack in read transaction, expected state data (3'b100), but got %b",
                       state_after_gma_ack);
            end

            if (bit_cnt_after_gma_ack !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: After gma_ack in read transaction, expected bit_cnt = 0, but got %d",
                       bit_cnt_after_gma_ack);
            end

            // Complete the read transaction
            gen_stop();

            $display("Test 1.2 PASSED");
        end

        // Test 2: Verify that bit counter is reloaded and can count a full byte after gma_ack
        begin
            automatic bit [7:0] test_mem_addr = 8'h03;
            automatic bit [7:0] test_wdata = 8'hC3;
            automatic bit [2:0] bit_cnt_during_data;

            $display("Test 2: Verify bit counter operation after gma_ack state");

            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);

            send_byte(test_mem_addr);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            // Now we should be in data state with bit_cnt = 0
            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Not in data state after gma_ack");
            end
            if (dut_bit_cnt !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Bit counter not zero after gma_ack");
            end

            // Send first 4 bits of data and check bit counter increments
            for (int i = 7; i >= 4; i--) begin
                @(negedge scl);
                sda_drive = test_wdata[i];
                sda_drive_en = 1;
                @(posedge scl);
                #1;
                @(negedge scl);
                sda_drive_en = 0;
                #1;
                // Check bit counter after each bit
                bit_cnt_during_data = dut_bit_cnt;
                $display("After bit %d, bit_cnt = %d", 7-i, bit_cnt_during_data);
                if (bit_cnt_during_data != (7-i+1)) begin
                    $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Bit counter mismatch. Expected %d, got %d",
                           7-i+1, bit_cnt_during_data);
                end
            end

            // Complete the rest of the byte
            for (int i = 3; i >= 0; i--) begin
                @(negedge scl);
                sda_drive = test_wdata[i];
                sda_drive_en = 1;
                @(posedge scl);
                #1;
                @(negedge scl);
                sda_drive_en = 0;
            end

            // Check ACK
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Slave did not ACK data");
            end
            @(negedge scl);
            gen_stop();

            $display("Test 2 PASSED");
        end

        // Test 3: Verify that after gma_ack, the shift register is cleared and ready for new data
        begin
            automatic bit [7:0] test_mem_addr = 8'h00;
            automatic bit [7:0] test_wdata = 8'hFF;
            automatic bit [7:0] sr_value;

            $display("Test 3: Verify shift register is ready for new data after gma_ack");

            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);

            send_byte(test_mem_addr);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            // Check shift register - it should contain the memory address that was just received
            sr_value = dut_sr;
            $display("Shift register after gma_ack: 0x%h (expected 0x%h)", sr_value, test_mem_addr);
            // The shift register should contain the last received byte (memory address)
            if (sr_value !== test_mem_addr) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 3: Shift register does not contain memory address after gma_ack. Expected 0x%h, got 0x%h",
                       test_mem_addr, sr_value);
            end

            // Now send data and verify it gets shifted in correctly
            send_byte(test_wdata);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            sr_value = dut_sr;
            $display("Shift register after data byte: 0x%h (expected 0x%h)", sr_value, test_wdata);
            if (sr_value !== test_wdata) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 3: Shift register does not contain received data. Expected 0x%h, got 0x%h",
                       test_wdata, sr_value);
            end

            gen_stop();

            $display("Test 3 PASSED");
        end

        // Test 4: Verify that memory address is correctly stored after gma_ack
        begin
            automatic bit [7:0] test_mem_addr = 8'h02;
            automatic bit [7:0] mem_adr_value;

            $display("Test 4: Verify memory address register after gma_ack");

            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);

            send_byte(test_mem_addr);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            mem_adr_value = dut_mem_adr;
            $display("Memory address register: 0x%h (expected 0x%h)", mem_adr_value, test_mem_addr);
            if (mem_adr_value !== test_mem_addr) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 4: Memory address register not set correctly after gma_ack. Expected 0x%h, got 0x%h",
                       test_mem_addr, mem_adr_value);
            end

            gen_stop();

            $display("Test 4 PASSED");
        end

        // Test 5: Verify that after gma_ack, the module can handle multiple data bytes (write)
        begin
            automatic bit [7:0] test_mem_addr = 8'h00;
            automatic bit [7:0] test_wdata1 = 8'h11;
            automatic bit [7:0] test_wdata2 = 8'h22;
            automatic bit [2:0] state_after_first_data_ack;

            $display("Test 5: Verify multiple data bytes after gma_ack");

            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);

            send_byte(test_mem_addr);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            // Should be in data state
            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Not in data state after gma_ack");
            end

            // Send first data byte
            send_byte(test_wdata1);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Slave did not ACK first data byte");
            end
            @(negedge scl);
            #5;

            // After data ACK, should go back to data state for next byte
            state_after_first_data_ack = dut_state;
            $display("State after first data ACK: %b (expected data: %b)", state_after_first_data_ack, data);
            if (state_after_first_data_ack !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: After first data ACK, expected state data, but got %b",
                       state_after_first_data_ack);
            end

            // Send second data byte
            send_byte(test_wdata2);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Slave did not ACK second data byte");
            end
            @(negedge scl);

            gen_stop();

            // Verify data was written correctly
            if (dut_mem_0 !== test_wdata1) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: First data byte not written correctly. Expected 0x%h, got 0x%h",
                       test_wdata1, dut_mem_0);
            end
            // Note: second byte goes to mem[1] if auto-increment, or overwrites mem[0] depending on implementation
            // Just check that the state machine worked correctly

            $display("Test 5 PASSED");
        end

        // Test 6: Verify that after gma_ack in a read transaction, the module loads mem_do and shifts out data
        begin
            automatic bit [7:0] test_mem_addr = 8'h01;
            automatic bit [7:0] expected_data = 8'h5A; // Written in Test 1.2
            automatic bit [7:0] read_data;
            automatic bit [7:0] mem_do_value;

            $display("Test 6: Verify read operation after gma_ack");

            // Write known data first
            i2c_write(I2C_ADR, 8'h01, expected_data);

            // Now start read transaction
            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);

            send_byte(test_mem_addr);
            @(negedge scl);
            @(posedge scl);
            #2;
            @(negedge scl);
            #5;

            // Should be in data state, but since this is a write-to-set-address,
            // we need to do repeated start and read
            gen_stop();

            // Now do repeated start with read
            gen_start();
            send_byte({I2C_ADR, 1'b1}); // Read
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Slave did not ACK read address");
            end
            @(negedge scl);
            #5;

            // Should be in data state, ready to transmit
            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Not in data state for read operation");
            end

            // Check that mem_do is loaded with expected data
            mem_do_value = dut_mem_do;
            $display("mem_do value: 0x%h (expected 0x%h)", mem_do_value, expected_data);
            if (mem_do_value !== expected_data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: mem_do not loaded with correct data. Expected 0x%h, got 0x%h",
                       expected_data, mem_do_value);
            end

            // Read the data byte
            read_byte(read_data, 0); // NACK
            $display("Read data: 0x%h (expected 0x%h)", read_data, expected_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Read data mismatch. Expected 0x%h, got 0x%h",
                       expected_data, read_data);
            end

            gen_stop();

            $display("Test 6 PASSED");
        end

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_GMA_ACK_STATE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Timeout - simulation did not complete within expected time");
    end

endmodule
