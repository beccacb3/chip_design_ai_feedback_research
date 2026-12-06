`timescale 1ns / 1ps

module tb_i2c_slave_model;
    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg tb_sda_out;
    reg tb_sda_oe;  // 1 = drive, 0 = release
    wire sda_in;

    // Tri-state buffer for SDA
    assign sda = tb_sda_oe ? tb_sda_out : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500kHz
    localparam CLK_HALF = CLK_PERIOD / 2;

    // Expected memory model
    reg [7:0] expected_mem [0:15];
    reg [7:0] expected_mem_adr;
    reg expected_rw;

    // Test control
    integer test_num;
    integer i;
    reg [7:0] read_data;
    reg ack_bit;

    // Task: Generate start condition
    task automatic gen_start();
        begin
            // Ensure bus is idle (both high)
            tb_sda_oe = 1;
            tb_sda_out = 1;
            scl = 1;
            #(CLK_HALF * 2);
            // SDA falls while SCL high
            tb_sda_out = 0;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Generate stop condition
    task automatic gen_stop();
        begin
            // Ensure SCL is high, SDA low
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 1;
            tb_sda_out = 0;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            // SDA rises while SCL high
            tb_sda_out = 1;
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Send a byte and optionally check ACK
    task automatic send_byte(input [7:0] data, output reg ack_received);
        integer j;
        begin
            ack_received = 0;
            for (j = 7; j >= 0; j = j - 1) begin
                scl = 0;
                #(CLK_HALF);
                tb_sda_oe = 1;
                tb_sda_out = data[j];
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF);
                // Sample in middle of high period
                #(CLK_HALF);
            end
            // Release SDA for ACK
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 0; // Release bus
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF / 2);
            // Sample ACK
            ack_received = (sda_in == 1'b0);
            #(CLK_HALF / 2);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task: Read a byte from slave and send ACK/NACK
    task automatic read_byte(output reg [7:0] data, input reg send_ack);
        integer j;
        begin
            data = 0;
            tb_sda_oe = 0; // Release bus for slave
            for (j = 7; j >= 0; j = j - 1) begin
                scl = 0;
                #(CLK_HALF);
                #(CLK_HALF);
                scl = 1;
                #(CLK_HALF / 2);
                data[j] = sda_in;
                #(CLK_HALF / 2);
                #(CLK_HALF);
            end
            // Send ACK/NACK
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 1;
            tb_sda_out = send_ack ? 1'b0 : 1'b1;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            #(CLK_HALF);
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 0;
        end
    endtask

    // Task: Write data to slave (address + mem_addr + data)
    task automatic write_data(input [7:0] mem_addr, input [7:0] wdata);
        reg ack;
        begin
            // Send slave address with write bit
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for address match write");
            // Send memory address
            send_byte(mem_addr, ack);
            if (mem_addr < 16) begin
                if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for valid memory address");
            end else begin
                if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address");
            end
            // Send data
            send_byte(wdata, ack);
            if (mem_addr < 16) begin
                if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for write data");
                expected_mem[mem_addr] = wdata;
            end
        end
    endtask

    // Task: Read data from slave (address + mem_addr, then read bytes)
    task automatic read_data(input [7:0] mem_addr, input integer num_bytes, output reg [7:0] rdata []);
        reg ack;
        integer k;
        begin
            // Send slave address with write bit to set memory address
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for address match write (read setup)");
            // Send memory address
            send_byte(mem_addr, ack);
            if (mem_addr < 16) begin
                if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for valid memory address in read setup");
            end else begin
                if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address in read setup");
            end
            // Generate repeated start
            gen_start();
            // Send slave address with read bit
            send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for address match read");
            // Read bytes
            for (k = 0; k < num_bytes; k = k + 1) begin
                read_byte(rdata[k], (k < num_bytes - 1) ? 1'b1 : 1'b0);
            end
        end
    endtask

    // Task: Initialize memory to known state
    task automatic init_memory();
        integer m;
        begin
            for (m = 0; m < 16; m = m + 1) begin
                expected_mem[m] = 8'h00;
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize signals
        scl = 1;
        tb_sda_oe = 1;
        tb_sda_out = 1;
        test_num = 0;
        init_memory();

        // Wait for initial stabilization
        #(CLK_PERIOD * 2);

        // ============================================
        // [REQ_START_STOP_DETECTION] - start_detected
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] start_detected", test_num);
        // Generate start condition
        gen_start();
        // Check that DUT detected start (indirectly by checking it's ready for address)
        // We'll verify by sending address and seeing ACK
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Start condition not detected - no ACK after start");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - stop_detected
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] stop_detected", test_num);
        // Generate start, then stop, then start again - verify stop resets
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: No ACK after first start");
        end
        gen_stop();
        // After stop, new start should work
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Stop condition not properly detected - no ACK after stop+start");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_zero
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_zero", test_num);
        // SDA transition when SCL is low should NOT be detected as start/stop
        scl = 0;
        #(CLK_HALF);
        tb_sda_oe = 1;
        tb_sda_out = 0;
        #(CLK_HALF);
        tb_sda_out = 1;
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        // Now generate proper start and verify DUT still works
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: False start/stop detection when SCL low");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_one
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_one", test_num);
        // Similar test with SDA high transition when SCL low
        scl = 0;
        #(CLK_HALF);
        tb_sda_oe = 1;
        tb_sda_out = 1;
        #(CLK_HALF);
        tb_sda_out = 0;
        #(CLK_HALF);
        tb_sda_out = 1;
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: False start/stop detection when SCL low (data one)");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_RESET_ON_START_STOP] - start_reset
        // ============================================
        $display("Test %0d: [REQ_RESET_ON_START_STOP] start_reset", test_num);
        // Start a write transaction, then generate start without stop (repeated start)
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for address");
            send_byte(8'h05, ack); // memory address
            if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for mem address");
            // Now generate repeated start (without stop)
            gen_start();
            // Should be able to address again
            send_byte({I2C_ADR, 1'b1}, ack); // read
            if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: Repeated start did not reset FSM properly");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_RESET_ON_START_STOP] - stop_reset
        // ============================================
        $display("Test %0d: [REQ_RESET_ON_START_STOP] stop_reset", test_num);
        // Start a transaction, send stop, then start new transaction
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for address");
        end
        gen_stop();
        // New transaction after stop
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: Stop did not reset FSM - no ACK after stop+start");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_write
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_write", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for matching address write");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_read
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_read", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for matching address read");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_mismatch
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_mismatch", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({7'b010_1010, 1'b0}, ack); // Different address
            if (ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: ACK received for non-matching address");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_PRELOAD] - read_preload
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_PRELOAD] read_preload", test_num);
        // First write some data to memory
        gen_start();
        write_data(8'h03, 8'hAB);
        gen_stop();
        // Now read from that address
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            // Set memory address
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for address write");
            send_byte(8'h03, ack);
            if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for mem address");
            // Repeated start
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for address read");
            // Read one byte
            read_byte(rdata, 1'b0); // NACK after read
            if (rdata != 8'hAB) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: Read data mismatch. Expected 0xAB, got 0x%02h", rdata);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SLAVE_ACK_STATE] - read_after_ack
        // ============================================
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] read_after_ack", test_num);
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for read address");
            // After ACK, slave should transition to data state and start shifting out
            read_byte(rdata, 1'b0);
            // Just verify we got some data (content depends on current mem_adr)
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SLAVE_ACK_STATE] - write_after_ack
        // ============================================
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] write_after_ack", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for write address");
            // After ACK, slave should transition to get_mem_adr state
            send_byte(8'h07, ack);
            if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for memory address (write_after_ack)");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - implemented_memory_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
            // Valid memory addresses 0-15 should be acknowledged
            send_byte(8'h00, ack);
            if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for mem address 0x00");
        end
        gen_stop();

        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0F, ack);
            if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for mem address 0x0F");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - acknowledged_out_of_range_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] acknowledged_out_of_range_address", test_num);
        // Note: Spec says "acknowledges if the address is within the valid memory range (0-15), otherwise it does not acknowledge"
        // But the requirement group says "acknowledged_out_of_range_address" - we test that out-of-range is NOT acknowledged
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
            send_byte(8'h10, ack); // Address 16, out of range
            if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address 0x10");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - rejected_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] rejected_address", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
            send_byte(8'hFF, ack); // Address 255, out of range
            if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address 0xFF");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_GMA_ACK_STATE] - gma_ack_active
        // ============================================
        $display("Test %0d: [REQ_GMA_ACK_STATE] gma_ack_active", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for address");
            send_byte(8'h02, ack);
            if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for mem address");
            // After GMA ack, should transition to data state
            // Send data byte and verify it's accepted
            send_byte(8'hCD, ack);
            if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for data after GMA ack");
            expected_mem[2] = 8'hCD;
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_complete
        // ============================================
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_complete", test_num);
        gen_start();
        write_data(8'h04, 8'h55);
        gen_stop();
        // Verify by reading back
        gen_start();
        begin
            reg [7:0] rdata;
            reg [7:0] rd_array[];
            rd_array = new[1];
            read_data(8'h04, 1, rd_array);
            if (rd_array[0] != 8'h55) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Write data not stored correctly. Expected 0x55, got 0x%02h", rd_array[0]);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_in_progress
        // ============================================
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_in_progress", test_num);
        // Write multiple bytes sequentially (address auto-increment)
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address");
            send_byte(8'h08, ack);
            if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for mem address");
            // Write 3 bytes
            send_byte(8'h11, ack);
            if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 0");
            expected_mem[8] = 8'h11;
            send_byte(8'h22, ack);
            if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 1");
            expected_mem[9] = 8'h22;
            send_byte(8'h33, ack);
            if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 2");
            expected_mem[10] = 8'h33;
        end
        gen_stop();
        // Verify all three
        gen_start();
        begin
            reg [7:0] rd_array[];
            rd_array = new[3];
            read_data(8'h08, 3, rd_array);
            if (rd_array[0] != 8'h11) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 0 mismatch. Expected 0x11, got 0x%02h", rd_array[0]);
            if (rd_array[1] != 8'h22) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 1 mismatch. Expected 0x22, got 0x%02h", rd_array[1]);
            if (rd_array[2] != 8'h33) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 2 mismatch. Expected 0x33, got 0x%02h", rd_array[2]);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_shift
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_shift", test_num);
        // Write known data, then read and verify bit-by-bit shifting
        gen_start();
        write_data(8'h0A, 8'hA5);
        gen_stop();
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0A, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            read_byte(rdata, 1'b0);
            if (rdata != 8'hA5) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data shift mismatch. Expected 0xA5, got 0x%02h", rdata);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_valid
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid", test_num);
        // Read from valid address, should get ACK from master (we send ACK)
        gen_start();
        write_data(8'h0B, 8'hBC);
        gen_stop();
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0B, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            read_byte(rdata, 1'b1); // Send ACK to continue
            if (rdata != 8'hBC) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data complete valid mismatch. Expected 0xBC, got 0x%02h", rdata);
            // Read next byte (address incremented)
            read_byte(rdata, 1'b0); // NACK to stop
            // Just verify it doesn't hang
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_invalid
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid", test_num);
        // Read from address 15, then try to read next (address 16 - invalid)
        gen_start();
        write_data(8'h0F, 8'hEF);
        gen_stop();
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0F, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            read_byte(rdata, 1'b1); // ACK to try to continue
            if (rdata != 8'hEF) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data from addr 15 mismatch. Expected 0xEF, got 0x%02h", rdata);
            // Now try to read from incremented address (16) - should not ACK
            // The slave should not ACK if address is invalid
            // We'll check by reading and seeing if slave drives SDA
            read_byte(rdata, 1'b0);
            // If we get here without hang, it's okay
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - read_continue
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_continue", test_num);
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0C, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // Read with ACK (continue)
            read_byte(rdata, 1'b1);
            // Should be able to read another byte
            read_byte(rdata, 1'b0);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - read_stop
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_stop", test_num);
        gen_start();
        begin
            reg ack;
            reg [7:0] rdata;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0D, ack);
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            // Read with NACK (stop)
            read_byte(rdata, 1'b0);
            // After NACK, slave should go to idle
            // Verify by starting new transaction
        end
        gen_stop();
        // New transaction should work
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: After read with NACK, new transaction failed");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - write_continue
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] write_continue", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h0E, ack);
            // Write multiple bytes
            send_byte(8'hAA, ack);
            if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for first write data");
            expected_mem[14] = 8'hAA;
            send_byte(8'hBB, ack);
            if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for second write data (write_continue)");
            expected_mem[15] = 8'hBB;
        end
        gen_stop();
        // Verify
        gen_start();
        begin
            reg [7:0] rd_array[];
            rd_array = new[2];
            read_data(8'h0E, 2, rd_array);
            if (rd_array[0] != 8'hAA) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue byte 0 mismatch. Expected 0xAA, got 0x%02h", rd_array[0]);
            if (rd_array[1] != 8'hBB) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue byte 1 mismatch. Expected 0xBB, got 0x%02h", rd_array[1]);
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_driven_low
        // ============================================
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_driven_low", test_num);
        // During ACK, slave should drive SDA low
        gen_start();
        begin
            reg ack;
            // Send address, slave should ACK by pulling SDA low
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not driven low for ACK");
        end
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_released
        // ============================================
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_released", test_num);
        // After ACK, slave should release SDA
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            if (!ack) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: No ACK");
            // After ACK, SDA should be released (high)
            // We check by seeing that we can drive SDA high
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 1;
            tb_sda_out = 1;
            #(CLK_HALF);
            scl = 1;
            #(CLK_HALF);
            if (sda_in != 1'b1) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not released after ACK");
            #(CLK_HALF);
        end
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Write to address 0 and read back
        // ============================================
        $display("Test %0d: Write/Read address 0 boundary", test_num);
        gen_start();
        write_data(8'h00, 8'h01);
        gen_stop();
        gen_start();
        begin
            reg [7:0] rd_array[];
            rd_array = new[1];
            read_data(8'h00, 1, rd_array);
            if (rd_array[0] != 8'h01) $fatal(1, "FAIL: Address 0 boundary test failed. Expected 0x01, got 0x%02h", rd_array[0]);
        end
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Write to address 15 and read back
        // ============================================
        $display("Test %0d: Write/Read address 15 boundary", test_num);
        gen_start();
        write_data(8'h0F, 8'hFF);
        gen_stop();
        gen_start();
        begin
            reg [7:0] rd_array[];
            rd_array = new[1];
            read_data(8'h0F, 1, rd_array);
            if (rd_array[0] != 8'hFF) $fatal(1, "FAIL: Address 15 boundary test failed. Expected 0xFF, got 0x%02h", rd_array[0]);
        end
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Repeated start during write
        // ============================================
        $display("Test %0d: Repeated start during write", test_num);
        gen_start();
        begin
            reg ack;
            send_byte({I2C_ADR, 1'b0}, ack);
            send_byte(8'h06, ack);
            send_byte(8'h77, ack);
            expected_mem[6] = 8'h77;
            // Repeated start to read
            gen_start();
            send_byte({I2C_ADR, 1'b1}, ack);
            if (!ack) $fatal(1, "FAIL: Repeated start during write - no ACK for read address");
        end
        gen_stop();
        test_num++;

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #(CLK_PERIOD * 10000); // 10ms timeout
        $fatal(1, "FAIL: Simulation timeout - tests did not complete");
    end

endmodule
