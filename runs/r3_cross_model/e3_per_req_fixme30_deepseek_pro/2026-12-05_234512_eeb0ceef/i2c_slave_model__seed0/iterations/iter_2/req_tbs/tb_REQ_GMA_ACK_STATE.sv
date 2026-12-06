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
    wire [2:0] dut_state;
    wire [2:0] dut_bit_cnt;
    wire [7:0] dut_sr;
    wire [7:0] dut_mem_adr;
    wire [7:0] dut_mem_do;
    wire [7:0] dut_mem_0;
    wire [7:0] dut_mem_1;
    wire [7:0] dut_mem_2;
    wire [7:0] dut_mem_3;

    assign dut_state   = dut.state;
    assign dut_bit_cnt = dut.bit_cnt;
    assign dut_sr      = dut.sr;
    assign dut_mem_adr = dut.mem_adr;
    assign dut_mem_do  = dut.mem_do;
    assign dut_mem_0   = dut.mem[0];
    assign dut_mem_1   = dut.mem[1];
    assign dut_mem_2   = dut.mem[2];
    assign dut_mem_3   = dut.mem[3];

    // Clock generation
    localparam CLK_HALF_PERIOD = 500; // 1 MHz clock

    // Module-level variables shared across tests
    bit [7:0] test_mem_addr;
    bit [7:0] test_wdata;
    bit [7:0] test_wdata1;
    bit [7:0] test_wdata2;
    bit [7:0] expected_data;
    bit [7:0] read_data;
    bit [7:0] sr_value;
    bit [7:0] mem_adr_value;
    bit [7:0] mem_do_value;
    bit [2:0] state_after_gma_ack;
    bit [2:0] bit_cnt_after_gma_ack;
    bit [2:0] state_after_first_data_ack;
    bit [2:0] bit_cnt_during_data;
    integer   i;

    // Task to wait for bus free condition (both SCL and SDA high)
    task automatic wait_bus_free;
        // Release SDA drive
        sda_drive_en = 0;
        // Ensure SCL is high
        scl = 1;
        // Wait for SDA to go high (pulled up)
        #100;
        // Verify bus is free
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Bus not free - SDA is low when it should be high");
        end
        // Additional settling time
        #(CLK_HALF_PERIOD * 4);
    endtask

    // Task to generate SCL pulses
    task automatic gen_scl_pulses(input int num_pulses);
        integer j;
        for (j = 0; j < num_pulses; j++) begin
            #(CLK_HALF_PERIOD) scl = 1;
            #(CLK_HALF_PERIOD) scl = 0;
        end
    endtask

    // Task to generate a single SCL pulse (low->high->low)
    task automatic gen_scl_pulse;
        #(CLK_HALF_PERIOD) scl = 1;
        #(CLK_HALF_PERIOD) scl = 0;
    endtask

    // Task to drive SDA with a byte (MSB first) during SCL low, then release for ACK
    task automatic send_byte(input [7:0] data_val);
        integer j;
        for (j = 7; j >= 0; j--) begin
            @(negedge scl);
            sda_drive = data_val[j];
            sda_drive_en = 1;
            @(posedge scl);
            #1;
            @(negedge scl);
        end
        sda_drive_en = 0;
    endtask

    // Task to send ACK (master ACK) by driving SDA low during 9th bit
    task automatic send_ack;
        @(negedge scl);
        sda_drive = 0;
        sda_drive_en = 1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive_en = 0;
    endtask

    // Task to send NACK (master NACK) by driving SDA high during 9th bit
    task automatic send_nack;
        @(negedge scl);
        sda_drive = 1;
        sda_drive_en = 1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive_en = 0;
    endtask

    // Task to generate START condition (SDA high->low while SCL high)
    task automatic gen_start;
        // Ensure bus is free first
        scl = 1;
        sda_drive = 1;
        sda_drive_en = 1;
        #(CLK_HALF_PERIOD);
        // Verify SDA is high before start
        if (sda_in !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Cannot generate START - SDA is not high");
        end
        sda_drive = 0;
        #(CLK_HALF_PERIOD);
        scl = 0;
        #(CLK_HALF_PERIOD);
        sda_drive_en = 0;
    endtask

    // Task to generate STOP condition (SDA low->high while SCL high)
    task automatic gen_stop;
        @(negedge scl);
        sda_drive = 0;
        sda_drive_en = 1;
        @(posedge scl);
        #(CLK_HALF_PERIOD/2);
        sda_drive = 1;
        #(CLK_HALF_PERIOD);
        scl = 0;
        sda_drive_en = 0;
        // After STOP, ensure bus returns to free state
        #(CLK_HALF_PERIOD * 2);
        scl = 1;
        #(CLK_HALF_PERIOD * 2);
    endtask

    // Task to read a byte from SDA (slave transmitting) and optionally send ACK/NACK
    task automatic read_byte(output [7:0] data_val, input bit ack);
        integer j;
        for (j = 7; j >= 0; j--) begin
            @(negedge scl);
            @(posedge scl);
            #2;
            data_val[j] = sda_in;
            @(negedge scl);
        end
        if (ack)
            send_ack();
        else
            send_nack();
    endtask

    // Task to perform a complete I2C write transaction
    task automatic i2c_write(input [6:0] dev_addr, input [7:0] mem_addr, input [7:0] wdata);
        gen_start();
        send_byte({dev_addr, 1'b0});
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK its address during write transaction");
        end
        @(negedge scl);
        send_byte(mem_addr);
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK memory address during write transaction");
        end
        @(negedge scl);
        send_byte(wdata);
        @(negedge scl);
        @(posedge scl);
        #2;
        if (sda_in !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Slave did not ACK data during write transaction");
        end
        @(negedge scl);
        gen_stop();
        wait_bus_free();
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 0;
        sda_drive = 1;
        sda_drive_en = 0;

        // Wait for initial stabilization
        #100;

        // Ensure bus is free before starting
        wait_bus_free();

        $display("=== Test: REQ_GMA_ACK_STATE - gma_ack_active ===");
        $display("Verifying that after acknowledging the memory address,");
        $display("the module transitions to the data state and reloads the bit counter.");

        // Test 1.1: Write transaction - verify state transition from gma_ack to data
        begin
            test_mem_addr = 8'h02;
            test_wdata = 8'hA5;

            $display("Test 1.1: Write transaction - check state after memory address ACK");

            gen_start();
            send_byte({I2C_ADR, 1'b0});

            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK its address");
            end
            @(negedge scl);

            send_byte(test_mem_addr);

            @(negedge scl);
            #1;
            if (dut_state !== gma_ack) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Expected state gma_ack (3'b011) before memory address ACK, but got %b",
                       dut_state);
            end

            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK memory address");
            end

            @(negedge scl);
            #5;

            state_after_gma_ack = dut_state;
            bit_cnt_after_gma_ack = dut_bit_cnt;

            $display("State after gma_ack: %b (expected data: %b)", state_after_gma_ack, data);
            $display("Bit counter after gma_ack: %d (expected 0)", bit_cnt_after_gma_ack);

            if (state_after_gma_ack !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: After gma_ack, expected state data (3'b100), but got %b",
                       state_after_gma_ack);
            end

            if (bit_cnt_after_gma_ack !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: After gma_ack, expected bit_cnt = 0, but got %d",
                       bit_cnt_after_gma_ack);
            end

            send_byte(test_wdata);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.1: Slave did not ACK data");
            end
            @(negedge scl);
            gen_stop();
            wait_bus_free();

            $display("Test 1.1 PASSED");
        end

        // Test 1.2: Read transaction - verify state transition from gma_ack to data
        begin
            test_mem_addr = 8'h01;

            $display("Test 1.2: Read transaction - check state after memory address ACK");

            // First, write some data to memory so read has something to return
            i2c_write(I2C_ADR, 8'h01, 8'h5A);

            gen_start();
            send_byte({I2C_ADR, 1'b0});
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Slave did not ACK its address");
            end
            @(negedge scl);

            send_byte(test_mem_addr);

            @(negedge scl);
            #1;
            if (dut_state !== gma_ack) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Expected state gma_ack before memory address ACK, but got %b",
                       dut_state);
            end

            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 1.2: Slave did not ACK memory address");
            end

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

            gen_stop();
            wait_bus_free();

            $display("Test 1.2 PASSED");
        end

        // Test 2: Verify that bit counter is reloaded and can count a full byte after gma_ack
        begin
            test_mem_addr = 8'h03;
            test_wdata = 8'hC3;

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

            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Not in data state after gma_ack");
            end
            if (dut_bit_cnt !== 3'b000) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Bit counter not zero after gma_ack");
            end

            // Send first 4 bits of data and check bit counter increments
            for (i = 7; i >= 4; i--) begin
                @(negedge scl);
                sda_drive = test_wdata[i];
                sda_drive_en = 1;
                @(posedge scl);
                #1;
                @(negedge scl);
                sda_drive_en = 0;
                #1;
                bit_cnt_during_data = dut_bit_cnt;
                $display("After bit %d, bit_cnt = %d", 7-i, bit_cnt_during_data);
                if (bit_cnt_during_data != (7-i+1)) begin
                    $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Bit counter mismatch. Expected %d, got %d",
                           7-i+1, bit_cnt_during_data);
                end
            end

            // Complete the rest of the byte
            for (i = 3; i >= 0; i--) begin
                @(negedge scl);
                sda_drive = test_wdata[i];
                sda_drive_en = 1;
                @(posedge scl);
                #1;
                @(negedge scl);
                sda_drive_en = 0;
            end

            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 2: Slave did not ACK data");
            end
            @(negedge scl);
            gen_stop();
            wait_bus_free();

            $display("Test 2 PASSED");
        end

        // Test 3: Verify that after gma_ack, the shift register is cleared and ready for new data
        begin
            test_mem_addr = 8'h00;
            test_wdata = 8'hFF;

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

            sr_value = dut_sr;
            $display("Shift register after gma_ack: 0x%h (expected 0x%h)", sr_value, test_mem_addr);
            if (sr_value !== test_mem_addr) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 3: Shift register does not contain memory address after gma_ack. Expected 0x%h, got 0x%h",
                       test_mem_addr, sr_value);
            end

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
            wait_bus_free();

            $display("Test 3 PASSED");
        end

        // Test 4: Verify that memory address is correctly stored after gma_ack
        begin
            test_mem_addr = 8'h02;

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
            wait_bus_free();

            $display("Test 4 PASSED");
        end

        // Test 5: Verify that after gma_ack, the module can handle multiple data bytes (write)
        begin
            test_mem_addr = 8'h00;
            test_wdata1 = 8'h11;
            test_wdata2 = 8'h22;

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

            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Not in data state after gma_ack");
            end

            send_byte(test_wdata1);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Slave did not ACK first data byte");
            end
            @(negedge scl);
            #5;

            state_after_first_data_ack = dut_state;
            $display("State after first data ACK: %b (expected data: %b)", state_after_first_data_ack, data);
            if (state_after_first_data_ack !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: After first data ACK, expected state data, but got %b",
                       state_after_first_data_ack);
            end

            send_byte(test_wdata2);
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: Slave did not ACK second data byte");
            end
            @(negedge scl);

            gen_stop();
            wait_bus_free();

            if (dut_mem_0 !== test_wdata1) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 5: First data byte not written correctly. Expected 0x%h, got 0x%h",
                       test_wdata1, dut_mem_0);
            end

            $display("Test 5 PASSED");
        end

        // Test 6: Verify that after gma_ack in a read transaction, the module loads mem_do and shifts out data
        begin
            test_mem_addr = 8'h01;
            expected_data = 8'h5A;

            $display("Test 6: Verify read operation after gma_ack");

            i2c_write(I2C_ADR, 8'h01, expected_data);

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

            gen_stop();
            wait_bus_free();

            gen_start();
            send_byte({I2C_ADR, 1'b1});
            @(negedge scl);
            @(posedge scl);
            #2;
            if (sda_in !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Slave did not ACK read address");
            end
            @(negedge scl);
            #5;

            if (dut_state !== data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Not in data state for read operation");
            end

            mem_do_value = dut_mem_do;
            $display("mem_do value: 0x%h (expected 0x%h)", mem_do_value, expected_data);
            if (mem_do_value !== expected_data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: mem_do not loaded with correct data. Expected 0x%h, got 0x%h",
                       expected_data, mem_do_value);
            end

            read_byte(read_data, 0);
            $display("Read data: 0x%h (expected 0x%h)", read_data, expected_data);
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Test 6: Read data mismatch. Expected 0x%h, got 0x%h",
                       expected_data, read_data);
            end

            gen_stop();
            wait_bus_free();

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
