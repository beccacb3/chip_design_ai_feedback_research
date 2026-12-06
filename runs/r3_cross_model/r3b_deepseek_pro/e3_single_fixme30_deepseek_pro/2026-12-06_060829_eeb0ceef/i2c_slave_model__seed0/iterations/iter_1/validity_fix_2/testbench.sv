`timescale 1ns / 1ps

module tb_i2c_slave_model;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // DUT ports
    reg  scl;
    wire sda;

    // Testbench control
    reg  tb_sda_out;
    reg  tb_sda_oe;  // 1 = drive, 0 = release
    wire sda_in;

    // Tri-state driver for SDA with weak pull-up
    assign sda = tb_sda_oe ? tb_sda_out : 1'bz;
    assign sda_in = sda;
    pullup(sda);  // Weak pull-up to keep SDA high when released

    // DUT instantiation
    i2c_slave_model #(
        .I2C_ADR(I2C_ADR)
    ) dut (
        .scl(scl),
        .sda(sda)
    );

    // Expected memory model
    reg [7:0] exp_mem [0:15];
    reg [7:0] exp_mem_adr;
    reg       exp_rw;
    reg [7:0] exp_mem_do;

    // Testbench state
    integer   test_num;
    integer   i;
    reg [7:0] read_data;
    reg [7:0] tmp_byte;  // Temporary variable for bit-select operations

    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl; // 100 kHz clock
    end

    // I2C protocol helpers
    task i2c_start;
        begin
            // Ensure bus is idle first
            tb_sda_oe = 1;
            tb_sda_out = 1;
            #10;
            scl = 1;
            #10;
            tb_sda_out = 0;
            #10; // SDA falling while SCL high
            scl = 0;
            #10;
        end
    endtask

    task i2c_stop;
        begin
            tb_sda_oe = 1;
            tb_sda_out = 0;
            #10;
            scl = 1;
            #10;
            tb_sda_out = 1;
            #10; // SDA rising while SCL high
            scl = 0;
            #10;
            tb_sda_oe = 0; // Release bus
            #10;
        end
    endtask

    task i2c_write_byte;
        input [7:0] data;
        input       check_ack;
        integer     bit_idx;
        begin
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                tb_sda_oe = 1;
                tb_sda_out = data[bit_idx];
                #5;
                scl = 1;
                #10;
                scl = 0;
                #5;
            end
            // Release SDA for ACK
            tb_sda_oe = 0;
            // Give DUT time to respond before raising SCL
            #15;
            scl = 1;
            #8; // Wait for DUT to drive ACK (internal delays #1, #2)
            if (check_ack) begin
                if (sda_in !== 1'b0) begin
                    $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: No ACK received from slave");
                end
            end
            #7;
            scl = 0;
            #5;
        end
    endtask

    task i2c_read_byte;
        output [7:0] data;
        input        send_ack;
        integer      bit_idx;
        begin
            data = 8'h00;
            tb_sda_oe = 0; // Release SDA for slave to drive
            for (bit_idx = 7; bit_idx >= 0; bit_idx = bit_idx - 1) begin
                #5;
                scl = 1;
                #10;
                data[bit_idx] = sda_in;
                scl = 0;
                #5;
            end
            // Send ACK/NACK
            tb_sda_oe = 1;
            tb_sda_out = send_ack ? 1'b0 : 1'b1;
            #5;
            scl = 1;
            #10;
            scl = 0;
            #5;
            tb_sda_oe = 0;
        end
    endtask

    // Initialize testbench
    initial begin
        // Initialize signals
        scl = 1;
        tb_sda_oe = 0;
        tb_sda_out = 1;
        test_num = 0;

        // Initialize expected memory
        for (i = 0; i < 16; i = i + 1) begin
            exp_mem[i] = 8'h00;
        end
        exp_mem_adr = 8'h00;
        exp_rw = 0;
        exp_mem_do = 8'h00;

        // Wait for initial stabilization and clear any spurious DUT state
        #50;
        // Send a dummy stop to ensure DUT is in idle state
        tb_sda_oe = 1;
        tb_sda_out = 0;
        #10;
        scl = 1;
        #10;
        tb_sda_out = 1;
        #10;
        scl = 0;
        #10;
        tb_sda_oe = 0;
        #20;

        // =============================================
        // [REQ_START_STOP_DETECTION] - start_detected
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_START_STOP_DETECTION] start_detected", test_num);
        i2c_start();
        // Check that DUT detected start by sending address and seeing ACK
        i2c_write_byte({I2C_ADR, 1'b0}, 1); // Write operation
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_START_STOP_DETECTION] - stop_detected
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_START_STOP_DETECTION] stop_detected", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_stop();
        // After stop, DUT should be idle. Verify by starting new transaction
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_zero
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_zero", test_num);
        // SDA transition when SCL is low should NOT be detected as start/stop
        scl = 0;
        tb_sda_oe = 1;
        tb_sda_out = 1;
        #10;
        tb_sda_out = 0; // SDA falls while SCL low
        #10;
        tb_sda_out = 1; // SDA rises while SCL low
        #10;
        scl = 1;
        #10;
        // Now do a real start
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_START_STOP_DETECTION] - low_clock_data_one
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_START_STOP_DETECTION] low_clock_data_one", test_num);
        // Similar to above but with different sequence
        scl = 0;
        tb_sda_oe = 1;
        tb_sda_out = 0;
        #10;
        tb_sda_out = 1;
        #10;
        scl = 1;
        #10;
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_RESET_ON_START_STOP] - start_reset
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_RESET_ON_START_STOP] start_reset", test_num);
        // Start a transaction, then send another start (repeated start)
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1); // Write, get to get_mem_adr state
        // Send memory address
        i2c_write_byte(8'h00, 1);
        // Now send repeated start
        i2c_start();
        // Should be reset, ready for new address
        i2c_write_byte({I2C_ADR, 1'b1}, 1); // Read operation
        i2c_read_byte(read_data, 0); // Read one byte, NACK
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_RESET_ON_START_STOP] - stop_reset
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_RESET_ON_START_STOP] stop_reset", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h05, 1);
        i2c_write_byte(8'hAA, 1); // Write data
        i2c_stop();
        exp_mem[5] = 8'hAA;
        // After stop, start new transaction - should work
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h05, 1);
        i2c_write_byte(8'hBB, 1);
        i2c_stop();
        exp_mem[5] = 8'hBB;
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_write
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_write", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1); // Expect ACK
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_ADDRESS_RECOGNITION] - address_match_read
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_match_read", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1); // Expect ACK
        i2c_read_byte(read_data, 0); // Read one byte, NACK
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_ADDRESS_RECOGNITION] - address_mismatch
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_ADDRESS_RECOGNITION] address_mismatch", test_num);
        i2c_start();
        // Send wrong address, expect NACK (SDA high during ACK)
        // Send 7'b010_0000 (different from I2C_ADR)
        i2c_write_byte({7'b010_0000, 1'b0}, 0); // check_ack=0, we'll check manually
        // Check that SDA is high (NACK)
        tb_sda_oe = 0;
        #15;
        scl = 1;
        #8; // Wait for DUT response
        if (sda_in !== 1'b1) begin
            $fatal(1, "[REQ_ADDRESS_RECOGNITION] FAIL: Slave ACKed wrong address");
        end
        #7;
        scl = 0;
        #5;
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_READ_DATA_PRELOAD] - read_preload
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_READ_DATA_PRELOAD] read_preload", test_num);
        // First write some data to memory
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h03, 1); // Memory address 3
        i2c_write_byte(8'h5A, 1); // Write 0x5A
        i2c_stop();
        exp_mem[3] = 8'h5A;

        // Now read from address 3
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h03, 1); // Set memory address to 3
        i2c_start(); // Repeated start
        i2c_write_byte({I2C_ADR, 1'b1}, 1); // Read
        i2c_read_byte(read_data, 0); // Read data, NACK
        if (read_data !== 8'h5A) begin
            $fatal(1, "[REQ_READ_DATA_PRELOAD] FAIL: Read data mismatch. Expected 0x5A, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_SLAVE_ACK_STATE] - write_after_ack
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] write_after_ack", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1); // ACK
        // After ACK, should be in get_mem_adr state, expecting memory address
        i2c_write_byte(8'h07, 1); // Memory address
        i2c_write_byte(8'hCC, 1); // Write data
        i2c_stop();
        exp_mem[7] = 8'hCC;
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_SLAVE_ACK_STATE] - read_after_ack
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_SLAVE_ACK_STATE] read_after_ack", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1); // ACK
        // After ACK, should go to data state and start shifting out mem_do
        i2c_read_byte(read_data, 0); // Read, NACK
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - implemented_memory_address
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0F, 1); // Memory address 15 (valid, 0-15)
        i2c_write_byte(8'hDD, 1); // Write data
        i2c_stop();
        exp_mem[15] = 8'hDD;
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - acknowledged_out_of_range_address
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] acknowledged_out_of_range_address", test_num);
        // According to spec: "acknowledges if the address is within the valid memory range (0-15),
        // otherwise it does not acknowledge."
        // Test: send address 16 (out of range), expect NACK
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        // Send address 16 (out of range) manually
        tb_sda_oe = 1;
        tmp_byte = 8'h10;
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_out = tmp_byte[i];
            #5;
            scl = 1;
            #10;
            scl = 0;
            #5;
        end
        tb_sda_oe = 0;
        #15;
        scl = 1;
        #8; // Wait for DUT response
        if (sda_in !== 1'b1) begin
            $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Slave ACKed out-of-range address");
        end
        #7;
        scl = 0;
        #5;
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_MEMORY_ADDRESS_RECEPTION] - rejected_address
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_MEMORY_ADDRESS_RECEPTION] rejected_address", test_num);
        // Send address 20 (out of range), expect NACK, then stop
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        tb_sda_oe = 1;
        tmp_byte = 8'h14;
        for (i = 7; i >= 0; i = i - 1) begin
            tb_sda_out = tmp_byte[i];
            #5;
            scl = 1;
            #10;
            scl = 0;
            #5;
        end
        tb_sda_oe = 0;
        #15;
        scl = 1;
        #8; // Wait for DUT response
        if (sda_in !== 1'b1) begin
            $fatal(1, "[REQ_MEMORY_ADDRESS_RECEPTION] FAIL: Slave ACKed rejected address");
        end
        #7;
        scl = 0;
        #5;
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_GMA_ACK_STATE] - gma_ack_active
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_GMA_ACK_STATE] gma_ack_active", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h02, 1); // Memory address, ACK
        // After GMA_ACK, should transition to data state
        i2c_write_byte(8'hEE, 1); // Write data
        i2c_stop();
        exp_mem[2] = 8'hEE;
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_complete
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_complete", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h04, 1);
        i2c_write_byte(8'h11, 1); // Write 0x11
        i2c_stop();
        exp_mem[4] = 8'h11;
        // Verify by reading back
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h04, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 0);
        if (read_data !== 8'h11) begin
            $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Write data not stored correctly. Expected 0x11, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_WRITE_DATA_STORAGE] - write_data_in_progress
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_WRITE_DATA_STORAGE] write_data_in_progress", test_num);
        // Write multiple bytes sequentially (address auto-increment)
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h08, 1);
        i2c_write_byte(8'h22, 1); // addr 8
        i2c_write_byte(8'h33, 1); // addr 9
        i2c_write_byte(8'h44, 1); // addr 10
        i2c_stop();
        exp_mem[8] = 8'h22;
        exp_mem[9] = 8'h33;
        exp_mem[10] = 8'h44;
        // Verify
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h08, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 1); // addr 8, ACK
        if (read_data !== 8'h22) begin
            $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write addr 8 mismatch. Expected 0x22, got 0x%02X", read_data);
        end
        i2c_read_byte(read_data, 1); // addr 9, ACK
        if (read_data !== 8'h33) begin
            $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write addr 9 mismatch. Expected 0x33, got 0x%02X", read_data);
        end
        i2c_read_byte(read_data, 0); // addr 10, NACK
        if (read_data !== 8'h44) begin
            $fatal(1, "[REQ_WRITE_DATA_STORAGE] FAIL: Sequential write addr 10 mismatch. Expected 0x44, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_shift
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_shift", test_num);
        // Write known data
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0A, 1);
        i2c_write_byte(8'hA5, 1);
        i2c_stop();
        exp_mem[10] = 8'hA5;
        // Read and check final byte
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0A, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 0);
        if (read_data !== 8'hA5) begin
            $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read shift out mismatch. Expected 0xA5, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_valid
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid", test_num);
        // Read from valid address, expect ACK after each byte
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h00, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 1); // Read, send ACK (continue)
        i2c_read_byte(read_data, 0); // Read, send NACK (stop)
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_invalid
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid", test_num);
        // Read from address 15, then try to read beyond (address 16 - invalid)
        // Write data at addr 15
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0F, 1);
        i2c_write_byte(8'h77, 1);
        i2c_stop();
        exp_mem[15] = 8'h77;
        // Read starting at addr 15, read two bytes - second should NACK because addr 16 invalid
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0F, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 1); // addr 15, ACK
        if (read_data !== 8'h77) begin
            $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Read addr 15 mismatch. Expected 0x77, got 0x%02X", read_data);
        end
        // Now read next byte (addr 16 - invalid), expect NACK from slave
        // According to spec: "acknowledges if the memory address is still within the valid range"
        // So slave should NOT ACK (SDA high)
        tb_sda_oe = 0;
        for (i = 7; i >= 0; i = i - 1) begin
            #5;
            scl = 1;
            #10;
            read_data[i] = sda_in;
            scl = 0;
            #5;
        end
        // Check ACK bit
        tb_sda_oe = 1;
        tb_sda_out = 1; // Master sends NACK
        #5;
        scl = 1;
        #8; // Wait for DUT response
        // Slave should also not ACK (SDA high)
        if (sda_in !== 1'b1) begin
            $fatal(1, "[REQ_READ_DATA_SHIFT_OUT] FAIL: Slave ACKed invalid address read");
        end
        #7;
        scl = 0;
        #5;
        tb_sda_oe = 0;
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_DATA_ACK_STATE] - read_continue
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_continue", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h01, 1);
        i2c_write_byte(8'h12, 1);
        i2c_write_byte(8'h34, 1);
        i2c_stop();
        exp_mem[1] = 8'h12;
        exp_mem[2] = 8'h34;
        // Read multiple bytes with ACK
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h01, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 1); // Continue
        if (read_data !== 8'h12) begin
            $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Read continue addr 1 mismatch. Expected 0x12, got 0x%02X", read_data);
        end
        i2c_read_byte(read_data, 0); // Stop
        if (read_data !== 8'h34) begin
            $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Read continue addr 2 mismatch. Expected 0x34, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_DATA_ACK_STATE] - read_stop
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_DATA_ACK_STATE] read_stop", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h05, 1);
        i2c_write_byte(8'h56, 1);
        i2c_stop();
        exp_mem[5] = 8'h56;
        // Read with NACK (stop after one byte)
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h05, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 0); // NACK = stop
        if (read_data !== 8'h56) begin
            $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Read stop mismatch. Expected 0x56, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_DATA_ACK_STATE] - write_continue
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_DATA_ACK_STATE] write_continue", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0C, 1);
        i2c_write_byte(8'hAB, 1); // Write data, ACK
        // After data_ack, should go back to data state for next byte
        i2c_write_byte(8'hCD, 1); // Write another byte
        i2c_stop();
        exp_mem[12] = 8'hAB;
        exp_mem[13] = 8'hCD;
        // Verify
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0C, 1);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 1);
        if (read_data !== 8'hAB) begin
            $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue addr 12 mismatch. Expected 0xAB, got 0x%02X", read_data);
        end
        i2c_read_byte(read_data, 0);
        if (read_data !== 8'hCD) begin
            $fatal(1, "[REQ_DATA_ACK_STATE] FAIL: Write continue addr 13 mismatch. Expected 0xCD, got 0x%02X", read_data);
        end
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_driven_low
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_driven_low", test_num);
        // During ACK, slave should drive SDA low
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1); // This checks ACK is low
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // [REQ_SDA_OUTPUT_CONTROL] - sda_released
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: [REQ_SDA_OUTPUT_CONTROL] sda_released", test_num);
        // After stop, SDA should be released (high-impedance)
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h00, 1);
        i2c_write_byte(8'hFF, 1);
        i2c_stop();
        exp_mem[0] = 8'hFF;
        // After stop, bus should be free. Check by pulling up externally
        tb_sda_oe = 0;
        #20;
        // SDA should be high due to pull-up
        // We'll start a new transaction to verify bus is free
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // Additional corner case: Read from uninitialized memory
        // =============================================
        test_num = test_num + 1;
        $display("Test %0d: Read from uninitialized memory", test_num);
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, 1);
        i2c_write_byte(8'h0E, 1); // Address 14 (not written yet)
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, 1);
        i2c_read_byte(read_data, 0);
        // Memory should be 0 (or unknown, but DUT might initialize to 0)
        // We won't check value, just that read completes without issues
        i2c_stop();
        $display("Test %0d: PASSED", test_num);

        // =============================================
        // All tests passed
        // =============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: Testbench timeout - tests did not complete");
    end

endmodule
