`timescale 1ns / 1ps

module tb_REQ_READ_DATA_SHIFT_OUT;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Tri-state control for SDA
    reg sda_out_en;
    reg sda_out_val;
    wire sda_in;

    assign sda = sda_out_en ? sda_out_val : 1'bz;
    assign sda_in = sda;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation: 100 kHz (10 us period)
    initial begin
        scl = 1'b1;
        forever #5000 scl = ~scl;
    end

    // Test control
    initial begin
        // Initialize signals
        sda_out_en = 1'b0;
        sda_out_val = 1'b1;

        // Wait for initial stabilization
        #10000;

        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();

        // All tests passed
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        $finish;
    end

    //====================================================================
    // Task: gen_start
    // Generate I2C start condition: SDA high->low while SCL high
    //====================================================================
    task automatic gen_start();
        begin
            @(posedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = 1'b0;
            #5000;
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    //====================================================================
    // Task: gen_stop
    // Generate I2C stop condition: SDA low->high while SCL high
    //====================================================================
    task automatic gen_stop();
        begin
            @(negedge scl);
            #1000;
            sda_out_en = 1'b1;
            sda_out_val = 1'b0;
            #1000;
            @(posedge scl);
            #1000;
            sda_out_val = 1'b1;
            #5000;
            sda_out_en = 1'b0;
            #1000;
        end
    endtask

    //====================================================================
    // Task: send_byte
    // Send 8 bits MSB-first, then check ACK if requested.
    // Drive data on negedge, sample ACK on next negedge after posedge
    // to allow DUT internal delays to settle.
    //====================================================================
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
            // Wait for DUT internal delays to drive SDA, then sample on next negedge
            @(negedge scl);
            #1000;
            if (check_ack) begin
                if (sda_in !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Expected ACK (SDA low) but got %b", sda_in);
                end
            end
            #1000;
        end
    endtask

    //====================================================================
    // Task: read_byte
    // Read 8 bits MSB-first from DUT, then optionally send ACK/NACK.
    // Sample SDA on negedge after posedge for data stability.
    //====================================================================
    task automatic read_byte(output [7:0] data, input send_ack);
        integer i;
        begin
            data = 8'h00;
            sda_out_en = 1'b0;
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                // Wait for DUT to drive stable data, then sample on next negedge
                @(negedge scl);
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

    //====================================================================
    // Task: write_mem
    // Write a byte to DUT memory at specified address.
    // Sequence: START + DEV_ADR(W) + MEM_ADR + DATA + STOP
    //====================================================================
    task automatic write_mem(input [7:0] addr, input [7:0] data);
        begin
            gen_start();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(addr, 1);
            send_byte(data, 1);
            gen_stop();
            #20000;
        end
    endtask

    //====================================================================
    // Task: start_read
    // Initiate a read from DUT memory at specified address.
    // Sequence: START + DEV_ADR(W) + MEM_ADR + STOP + START + DEV_ADR(R)
    //====================================================================
    task automatic start_read(input [7:0] addr);
        begin
            gen_start();
            send_byte({I2C_ADR, 1'b0}, 1);
            send_byte(addr, 1);
            gen_stop();
            #20000;
            gen_start();
            send_byte({I2C_ADR, 1'b1}, 1);
        end
    endtask

    //====================================================================
    // Test: read_data_shift
    // Verify data shifting out from mem_do on each SCL cycle during read.
    //====================================================================
    task automatic test_read_data_shift();
        reg [7:0] read_data;
        reg [7:0] expected_data;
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
            read_byte(read_data, 1);
            expected_data = 8'hA5;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read second byte (should be 0x5A)
            read_byte(read_data, 1);
            expected_data = 8'h5A;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read third byte (should be 0x3C)
            read_byte(read_data, 1);
            expected_data = 8'h3C;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read fourth byte (should be 0xC3)
            read_byte(read_data, 1);
            expected_data = 8'hC3;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            gen_stop();
            #20000;

            $display("test_read_data_shift PASSED");
        end
    endtask

    //====================================================================
    // Test: read_data_complete_valid
    // Verify DUT transitions to data_ack and acknowledges when memory
    // address is within valid range (0-3) after byte completion.
    //====================================================================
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

            // Read byte 0 (valid)
            read_byte(read_data, 1);
            expected_data = 8'h11;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 1 (valid)
            read_byte(read_data, 1);
            expected_data = 8'h22;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 2 (valid)
            read_byte(read_data, 1);
            expected_data = 8'h33;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Read byte 3 (valid)
            read_byte(read_data, 1);
            expected_data = 8'h44;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid address read mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            gen_stop();
            #20000;

            $display("test_read_data_complete_valid PASSED");
        end
    endtask

    //====================================================================
    // Test: read_data_complete_invalid
    // Verify DUT does NOT acknowledge when memory address exceeds valid
    // range (>=4) after byte completion.
    //====================================================================
    task automatic test_read_data_complete_invalid();
        reg [7:0] read_data;
        reg [7:0] expected_data;
        reg sda_val_during_ack;
        integer i;
        begin
            $display("Running test_read_data_complete_invalid...");

            // Initialize memory
            write_mem(8'h00, 8'hAA);
            write_mem(8'h01, 8'hBB);
            write_mem(8'h02, 8'hCC);
            write_mem(8'h03, 8'hDD);

            // Start read from address 0x00
            start_read(8'h00);

            // Read bytes 0-3 (all valid, send ACK each time)
            read_byte(read_data, 1);
            expected_data = 8'hAA;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 0 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            read_byte(read_data, 1);
            expected_data = 8'hBB;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 1 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            read_byte(read_data, 1);
            expected_data = 8'hCC;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 2 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            read_byte(read_data, 1);
            expected_data = 8'hDD;
            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Invalid test: byte 3 mismatch. Expected 0x%02h, got 0x%02h", expected_data, read_data);
            end

            // Now memory address should be 4 (invalid).
            // Read next byte without sending ACK from master;
            // check that DUT does NOT drive SDA low for ACK.
            sda_out_en = 1'b0;
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                #1000;
                @(posedge scl);
                @(negedge scl);
                #1000;
                read_data[i] = sda_in;
            end

            // Sample ACK bit on negedge after posedge
            @(negedge scl);
            #1000;
            sda_out_en = 1'b0;
            #1000;
            @(posedge scl);
            @(negedge scl);
            #1000;
            sda_val_during_ack = sda_in;

            // DUT should NOT drive SDA low for invalid address
            if (sda_val_during_ack !== 1'b1 && sda_val_during_ack !== 1'bz) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] DUT acknowledged invalid memory address. SDA was %b", sda_val_during_ack);
            end

            @(negedge scl);
            #1000;

            gen_stop();
            #20000;

            $display("test_read_data_complete_invalid PASSED");
        end
    endtask

endmodule
