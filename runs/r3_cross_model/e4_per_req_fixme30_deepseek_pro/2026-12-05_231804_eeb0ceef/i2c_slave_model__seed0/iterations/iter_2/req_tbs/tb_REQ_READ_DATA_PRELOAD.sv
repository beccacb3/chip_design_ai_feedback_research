`timescale 1ns / 1ps

module tb_REQ_READ_DATA_PRELOAD;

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
    // Sample delay: sample near end of SCL high to allow DUT internal delays (#1, #2) to settle
    localparam SAMPLE_DELAY = CLK_HALF - 20;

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
            #(SAMPLE_DELAY);
            // Sample acknowledge after DUT has had time to drive
            ack = sda_in;
            #(CLK_HALF - SAMPLE_DELAY);
            scl = 0;
            #(CLK_HALF);
        end
    endtask

    // Task to read a byte and send acknowledge
    // The extra_delay_first_bit parameter adds settling time before the first SCL
    // rising edge of the data phase, allowing the DUT to transition from driving
    // the ACK to driving the first data bit (mem_do[7]).
    task automatic i2c_read_byte;
        output [7:0] data;
        input send_ack;  // 1 = ACK, 0 = NACK
        integer i;
        begin
            data = 8'h00;
            sda_drv_en = 0;

            // Allow DUT to release ACK and start driving first data bit
            // The DUT uses #1/#2 internal delays; this extra settling time
            // prevents sampling while sda_o is still transitioning.
            #(CLK_HALF);

            for (i = 7; i >= 0; i = i - 1) begin
                scl = 1;
                // Sample near end of SCL high to allow DUT internal delays to settle
                #(SAMPLE_DELAY);
                data[i] = sda_in;
                #(CLK_HALF - SAMPLE_DELAY);
                scl = 0;
                #(CLK_HALF);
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
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address write");
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address");
            end

            // Send data
            i2c_send_byte(write_data, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on data write");
            end

            // Stop condition
            i2c_stop();
        end
    endtask

    // Task to read data from a specific memory address
    // Uses a combined format: START + device_addr(W) + mem_addr + REPEATED_START + device_addr(R) + read_data + STOP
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
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address write for read setup");
            end

            // Send memory address
            i2c_send_byte(mem_addr, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on memory address for read setup");
            end

            // Repeated start
            i2c_start();

            // Send device address with read bit (1)
            i2c_send_byte({I2C_ADR, 1'b1}, ack);
            if (ack !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK on device address read");
            end

            // Read data byte (send NACK after read to signal end of transfer)
            i2c_read_byte(read_data, 1'b0);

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
            test_data = 8'hA0 + i[7:0];
            i2c_write_mem(i[7:0], test_data);
            #1000;
        end

        // Now read back all memory locations and verify data
        for (i = 0; i < 4; i = i + 1) begin
            expected_data = 8'hA0 + i[7:0];
            i2c_read_mem(i[7:0], read_data);
            #1000;

            if (read_data !== expected_data) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at address %0d. Expected: %h, Got: %h",
                       i, expected_data, read_data);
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
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Pattern 0x55 readback failed. Expected: 55, Got: %h", read_data);
        end
        $display("Pattern 0x55 readback: PASS");

        // Write pattern 0xAA to address 1
        i2c_write_mem(8'h01, 8'hAA);
        #1000;
        i2c_read_mem(8'h01, read_data);
        #1000;
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Pattern 0xAA readback failed. Expected: AA, Got: %h", read_data);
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
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Address 2 readback failed. Expected: 11, Got: %h", read_data);
        end
        $display("Address 2 readback: PASS");

        // Read from address 3
        i2c_read_mem(8'h03, read_data);
        #1000;
        if (read_data !== 8'h22) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Address 3 readback failed. Expected: 22, Got: %h", read_data);
        end
        $display("Address 3 readback: PASS");

        // Test 4: Verify preload after write to same address
        // Write to address 0, then read back immediately
        i2c_write_mem(8'h00, 8'hCC);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'hCC) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Post-write readback failed. Expected: CC, Got: %h", read_data);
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
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] First sequential read failed. Expected: DD, Got: %h", read_data);
        end

        i2c_read_mem(8'h01, read_data);
        #1000;
        if (read_data !== 8'hDD) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Second sequential read failed. Expected: DD, Got: %h", read_data);
        end
        $display("Sequential reads from same address: PASS");

        // Test 6: Verify preload with boundary values
        // Write 0x00 to address 0
        i2c_write_mem(8'h00, 8'h00);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Zero value readback failed. Expected: 00, Got: %h", read_data);
        end
        $display("Zero value readback: PASS");

        // Write 0xFF to address 0
        i2c_write_mem(8'h00, 8'hFF);
        #1000;
        i2c_read_mem(8'h00, read_data);
        #1000;
        if (read_data !== 8'hFF) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Max value readback failed. Expected: FF, Got: %h", read_data);
        end
        $display("Max value readback: PASS");

        // All tests passed
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
