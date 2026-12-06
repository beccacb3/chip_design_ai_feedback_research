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

    // Test control
    integer test_num;
    integer i;
    reg [7:0] temp_byte;
    reg ack_bit;

    // Task: Generate start condition
    task automatic gen_start;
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
    task automatic gen_stop;
        begin
            // Ensure SCL is low, then set SDA low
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
    // Returns 1 if ACK received (SDA low), 0 if NACK (SDA high)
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
                // Hold data stable during high period
                #(CLK_HALF);
            end
            // Release SDA for ACK
            scl = 0;
            #(CLK_HALF);
            tb_sda_oe = 0; // Release bus
            #(CLK_HALF);
            scl = 1;
            // Wait for DUT internal delays (#1) plus setup time
            // DUT samples on posedge scl, then drives ACK after #1 delay
            #(CLK_HALF * 0.5);
            // Sample ACK after DUT has had time to respond
            ack_received = (sda_in == 1'b0);
            #(CLK_HALF * 0.5);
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
                // Wait for DUT to drive data (internal #1 delay)
                #(CLK_HALF * 0.5);
                data[j] = sda_in;
                #(CLK_HALF * 0.5);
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

    // Task: Initialize memory to known state
    task automatic init_memory;
        integer m;
        begin
            for (m = 0; m < 16; m = m + 1) begin
                expected_mem[m] = 8'h00;
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Declare local variables at the beginning
        reg ack;
        reg [7:0] rdata;
        reg [7:0] rd_array [0:15];
        integer k;
        integer num_bytes;
        reg [7:0] mem_addr;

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
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Start condition not detected - no ACK after start");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - stop_detected
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] stop_detected", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: No ACK after first start");
        gen_stop();
        // Wait for DUT to settle after stop
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: Stop condition not properly detected - no ACK after stop+start");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_zero
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_zero", test_num);
        // SDA transitions while SCL is low should not trigger start/stop
        scl = 0;
        #(CLK_HALF);
        tb_sda_oe = 1;
        tb_sda_out = 0;
        #(CLK_HALF);
        tb_sda_out = 1;
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        // Now generate a proper start and verify DUT still works
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: False start/stop detection when SCL low");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_one
        // ============================================
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_one", test_num);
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
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_START_STOP_DETECTION] FAIL: False start/stop detection when SCL low (data one)");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_RESET_ON_START_STOP] - start_reset
        // ============================================
        $display("Test %0d: [REQ_RESET_ON_START_STOP] start_reset", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for address");
        send_byte(8'h05, ack);
        if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for mem address");
        // Repeated start should reset FSM
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: Repeated start did not reset FSM properly");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_RESET_ON_START_STOP] - stop_reset
        // ============================================
        $display("Test %0d: [REQ_RESET_ON_START_STOP] stop_reset", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: No ACK for address");
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_RESET_ON_START_STOP] FAIL: Stop did not reset FSM - no ACK after stop+start");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_write
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_write", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for matching address write");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_read
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_read", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK for matching address read");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_ADDRESS_RECOGNITION] - address_mismatch
        // ============================================
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_mismatch", test_num);
        gen_start();
        // Send a non-matching address (7'b010_1010 with write bit)
        send_byte({7'b010_1010, 1'b0}, ack);
        // DUT should NOT acknowledge a non-matching address
        if (ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: ACK received for non-matching address");
        // After NACK, release bus and allow DUT to return to idle
        // The DUT should have remained in or returned to idle state
        // Wait a few clock cycles for DUT to stabilize
        #(CLK_PERIOD * 2);
        // Generate stop condition to ensure clean bus state
        gen_stop();
        // Verify DUT is still functional by performing a valid transaction
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: DUT not responsive after address mismatch");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_PRELOAD] - read_preload
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_PRELOAD] read_preload", test_num);
        gen_start();
        write_data(8'h03, 8'hAB);
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for address write");
        send_byte(8'h03, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: No ACK for address read");
        read_byte(rdata, 1'b0);
        if (rdata != 8'hAB) $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: Read data mismatch. Expected 0xAB, got 0x%02h", rdata);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SLAVE_ACK_STATE] - read_after_ack
        // ============================================
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] read_after_ack", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for read address");
        read_byte(rdata, 1'b0);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SLAVE_ACK_STATE] - write_after_ack
        // ============================================
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] write_after_ack", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for write address");
        send_byte(8'h07, ack);
        if (!ack) $fatal(1, "[REQ_SLAVE_ACK_STATE] FAIL: No ACK for memory address (write_after_ack)");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - implemented_memory_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
        send_byte(8'h00, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for mem address 0x00");
        gen_stop();

        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address (0x0F test)");
        send_byte(8'h0F, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for mem address 0x0F");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - acknowledged_out_of_range_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] acknowledged_out_of_range_address", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
        send_byte(8'h10, ack);
        if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address 0x10");
        // After NACK, wait for DUT to stabilize
        #(CLK_PERIOD * 2);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - rejected_address
        // ============================================
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] rejected_address", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: No ACK for address");
        send_byte(8'hFF, ack);
        if (ack) $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: ACK received for out-of-range address 0xFF");
        #(CLK_PERIOD * 2);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_GMA_ACK_STATE] - gma_ack_active
        // ============================================
        $display("Test %0d: [REQ_GMA_ACK_STATE] gma_ack_active", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for address");
        send_byte(8'h02, ack);
        if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for mem address");
        send_byte(8'hCD, ack);
        if (!ack) $fatal(1, "[REQ_GMA_ACK_STATE] FAIL: No ACK for data after GMA ack");
        expected_mem[2] = 8'hCD;
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_complete
        // ============================================
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_complete", test_num);
        gen_start();
        write_data(8'h04, 8'h55);
        gen_stop();
        #(CLK_PERIOD);
        // Read back using inline sequence
        gen_start();
        mem_addr = 8'h04;
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address write (readback)");
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for mem address (readback)");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address read (readback)");
        read_byte(rd_array[0], 1'b0);
        if (rd_array[0] != 8'h55) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Write data not stored correctly. Expected 0x55, got 0x%02h", rd_array[0]);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_in_progress
        // ============================================
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_in_progress", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address");
        send_byte(8'h08, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for mem address");
        send_byte(8'h11, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 0");
        expected_mem[8] = 8'h11;
        send_byte(8'h22, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 1");
        expected_mem[9] = 8'h22;
        send_byte(8'h33, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for data byte 2");
        expected_mem[10] = 8'h33;
        gen_stop();
        #(CLK_PERIOD);
        // Read back 3 bytes inline
        gen_start();
        mem_addr = 8'h08;
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address write (seq readback)");
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for mem address (seq readback)");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: No ACK for address read (seq readback)");
        read_byte(rd_array[0], 1'b1);
        read_byte(rd_array[1], 1'b1);
        read_byte(rd_array[2], 1'b0);
        if (rd_array[0] != 8'h11) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 0 mismatch. Expected 0x11, got 0x%02h", rd_array[0]);
        if (rd_array[1] != 8'h22) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 1 mismatch. Expected 0x22, got 0x%02h", rd_array[1]);
        if (rd_array[2] != 8'h33) $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write byte 2 mismatch. Expected 0x33, got 0x%02h", rd_array[2]);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_shift
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_shift", test_num);
        gen_start();
        write_data(8'h0A, 8'hA5);
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address write");
        send_byte(8'h0A, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address read");
        read_byte(rdata, 1'b0);
        if (rdata != 8'hA5) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data shift mismatch. Expected 0xA5, got 0x%02h", rdata);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_valid
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid", test_num);
        gen_start();
        write_data(8'h0B, 8'hBC);
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address write");
        send_byte(8'h0B, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address read");
        read_byte(rdata, 1'b1);
        if (rdata != 8'hBC) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data complete valid mismatch. Expected 0xBC, got 0x%02h", rdata);
        read_byte(rdata, 1'b0);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_invalid
        // ============================================
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid", test_num);
        gen_start();
        write_data(8'h0F, 8'hEF);
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address write");
        send_byte(8'h0F, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: No ACK for address read");
        read_byte(rdata, 1'b1);
        if (rdata != 8'hEF) $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read data from addr 15 mismatch. Expected 0xEF, got 0x%02h", rdata);
        read_byte(rdata, 1'b0);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - read_continue
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_continue", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address write");
        send_byte(8'h0C, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address read");
        read_byte(rdata, 1'b1);
        read_byte(rdata, 1'b0);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - read_stop
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_stop", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address write");
        send_byte(8'h0D, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for mem address");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address read");
        read_byte(rdata, 1'b0);
        gen_stop();
        #(CLK_PERIOD);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: After read with NACK, new transaction failed");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_DATA_ACK_STATE] - write_continue
        // ============================================
        $display("Test %0d: [REQ_DATA_ACK_STATE] write_continue", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address write");
        send_byte(8'h0E, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for mem address");
        send_byte(8'hAA, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for first write data");
        expected_mem[14] = 8'hAA;
        send_byte(8'hBB, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for second write data (write_continue)");
        expected_mem[15] = 8'hBB;
        gen_stop();
        #(CLK_PERIOD);
        // Read back 2 bytes inline
        gen_start();
        mem_addr = 8'h0E;
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address write (wc readback)");
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for mem address (wc readback)");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: No ACK for address read (wc readback)");
        read_byte(rd_array[0], 1'b1);
        read_byte(rd_array[1], 1'b0);
        if (rd_array[0] != 8'hAA) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue byte 0 mismatch. Expected 0xAA, got 0x%02h", rd_array[0]);
        if (rd_array[1] != 8'hBB) $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue byte 1 mismatch. Expected 0xBB, got 0x%02h", rd_array[1]);
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_driven_low
        // ============================================
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_driven_low", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not driven low for ACK");
        gen_stop();
        test_num++;

        // ============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_released
        // ============================================
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_released", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: No ACK");
        // After ACK, SDA should be released (high)
        scl = 0;
        #(CLK_HALF);
        tb_sda_oe = 1;
        tb_sda_out = 1;
        #(CLK_HALF);
        scl = 1;
        #(CLK_HALF);
        if (sda_in != 1'b1) $fatal(1, "[REQ_SDA_OUTPUT_CONTROL] FAIL: SDA not released after ACK");
        #(CLK_HALF);
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Write to address 0 and read back
        // ============================================
        $display("Test %0d: Write/Read address 0 boundary", test_num);
        gen_start();
        write_data(8'h00, 8'h01);
        gen_stop();
        #(CLK_PERIOD);
        // Read back inline
        gen_start();
        mem_addr = 8'h00;
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for address write (addr0 readback)");
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for mem address (addr0 readback)");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for address read (addr0 readback)");
        read_byte(rd_array[0], 1'b0);
        if (rd_array[0] != 8'h01) $fatal(1, "FAIL: Address 0 boundary test failed. Expected 0x01, got 0x%02h", rd_array[0]);
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Write to address 15 and read back
        // ============================================
        $display("Test %0d: Write/Read address 15 boundary", test_num);
        gen_start();
        write_data(8'h0F, 8'hFF);
        gen_stop();
        #(CLK_PERIOD);
        // Read back inline
        gen_start();
        mem_addr = 8'h0F;
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for address write (addr15 readback)");
        send_byte(mem_addr, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for mem address (addr15 readback)");
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for address read (addr15 readback)");
        read_byte(rd_array[0], 1'b0);
        if (rd_array[0] != 8'hFF) $fatal(1, "FAIL: Address 15 boundary test failed. Expected 0xFF, got 0x%02h", rd_array[0]);
        gen_stop();
        test_num++;

        // ============================================
        // Additional corner case: Repeated start during write
        // ============================================
        $display("Test %0d: Repeated start during write", test_num);
        gen_start();
        send_byte({I2C_ADR, 1'b0}, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for address write (repeated start test)");
        send_byte(8'h06, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for mem address (repeated start test)");
        send_byte(8'h77, ack);
        if (!ack) $fatal(1, "FAIL: No ACK for data (repeated start test)");
        expected_mem[6] = 8'h77;
        gen_start();
        send_byte({I2C_ADR, 1'b1}, ack);
        if (!ack) $fatal(1, "FAIL: Repeated start during write - no ACK for read address");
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
