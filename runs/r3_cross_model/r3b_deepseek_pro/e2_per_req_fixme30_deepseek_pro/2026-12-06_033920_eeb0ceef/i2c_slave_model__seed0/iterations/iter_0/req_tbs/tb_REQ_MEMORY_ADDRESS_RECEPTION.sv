`timescale 1ns / 1ps

module tb_REQ_MEMORY_ADDRESS_RECEPTION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;

    // Testbench signals
    reg scl;
    wire sda;

    // Internal testbench signals
    reg sda_drv;
    reg sda_drv_en;
    wire sda_in;

    // Assign sda as inout
    assign sda = sda_drv_en ? sda_drv : 1'bz;
    assign sda_in = sda;

    // Clock generation
    localparam CLK_PERIOD = 1000; // 1us period, 500ns half period
    reg clk_free_run;

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Testbench tasks
    task automatic i2c_start;
        begin
            // Ensure bus is idle (both high)
            sda_drv_en = 1;
            sda_drv = 1;
            scl = 1;
            #(CLK_PERIOD/2);
            // SDA goes low while SCL is high
            sda_drv = 0;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
        end
    endtask

    task automatic i2c_stop;
        begin
            // SDA low, SCL low
            sda_drv_en = 1;
            sda_drv = 0;
            scl = 0;
            #(CLK_PERIOD/2);
            // SCL high
            scl = 1;
            #(CLK_PERIOD/2);
            // SDA goes high while SCL is high
            sda_drv = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drv_en = 0;
        end
    endtask

    task automatic i2c_write_byte(input [7:0] data, output ack);
        integer i;
        begin
            sda_drv_en = 1;
            for (i = 7; i >= 0; i = i - 1) begin
                sda_drv = data[i];
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD/2);
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Release SDA for ACK
            sda_drv_en = 0;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            ack = sda_in;
            scl = 0;
            #(CLK_PERIOD/2);
        end
    endtask

    task automatic i2c_read_byte(input ack, output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            sda_drv_en = 0;
            for (i = 7; i >= 0; i = i - 1) begin
                #(CLK_PERIOD/2);
                scl = 1;
                #(CLK_PERIOD/2);
                data[i] = sda_in;
                scl = 0;
                #(CLK_PERIOD/2);
            end
            // Send ACK/NACK
            sda_drv_en = 1;
            sda_drv = ack ? 1'b0 : 1'b1;
            #(CLK_PERIOD/2);
            scl = 1;
            #(CLK_PERIOD/2);
            scl = 0;
            #(CLK_PERIOD/2);
            sda_drv_en = 0;
        end
    endtask

    // Main test sequence
    initial begin
        reg ack;
        reg [7:0] read_data;
        integer i;

        // Initialize signals
        scl = 0;
        sda_drv_en = 0;
        sda_drv = 1;
        clk_free_run = 0;

        // Wait for initial stabilization
        #100;

        // ============================================
        // Test 1: implemented_memory_address
        // Write operation with valid memory address (0-15)
        // ============================================
        $display("Test 1: implemented_memory_address - Write with valid address 0x05");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0x05 (valid, within 0-15)
        i2c_write_byte(8'h05, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid memory address 0x05");
        end

        // Send some data to complete the write
        i2c_write_byte(8'hAA, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte");
        end

        i2c_stop();
        $display("Test 1 PASSED");

        // ============================================
        // Test 2: acknowledged_out_of_range_address
        // Write operation with out-of-range address (16-255)
        // According to spec: "if the address is within the valid memory range (0-15),
        // otherwise it does not acknowledge"
        // ============================================
        $display("Test 2: acknowledged_out_of_range_address - Write with out-of-range address 0x10");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0x10 (out of range, > 15)
        i2c_write_byte(8'h10, ack);
        // Spec says: does not acknowledge if address is not within 0-15
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave should NOT have ACKed out-of-range address 0x10");
        end

        i2c_stop();
        $display("Test 2 PASSED");

        // ============================================
        // Test 3: rejected_address
        // Write operation with another out-of-range address (0xFF)
        // ============================================
        $display("Test 3: rejected_address - Write with out-of-range address 0xFF");
        i2c_start();
        // Send slave address + write bit (0)
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        // Send memory address 0xFF (out of range)
        i2c_write_byte(8'hFF, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave should NOT have ACKed out-of-range address 0xFF");
        end

        i2c_stop();
        $display("Test 3 PASSED");

        // ============================================
        // Test 4: Boundary check - address 0x00 (valid)
        // ============================================
        $display("Test 4: Boundary check - address 0x00 (valid)");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h00, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid boundary address 0x00");
        end

        i2c_write_byte(8'hBB, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after address 0x00");
        end

        i2c_stop();
        $display("Test 4 PASSED");

        // ============================================
        // Test 5: Boundary check - address 0x0F (valid, max)
        // ============================================
        $display("Test 5: Boundary check - address 0x0F (valid, max)");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h0F, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid boundary address 0x0F");
        end

        i2c_write_byte(8'hCC, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after address 0x0F");
        end

        i2c_stop();
        $display("Test 5 PASSED");

        // ============================================
        // Test 6: Read operation - memory address reception
        // Read operation also requires memory address reception
        // ============================================
        $display("Test 6: Read operation - memory address reception");
        i2c_start();
        // Send slave address + read bit (1)
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address for read");
        end

        // Read a byte (master reads from slave)
        i2c_read_byte(1'b1, read_data); // NACK after read
        i2c_stop();
        $display("Test 6 PASSED");

        // ============================================
        // Test 7: Multiple valid addresses in sequence
        // ============================================
        $display("Test 7: Multiple valid addresses in sequence");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h03, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x03");
        end

        i2c_write_byte(8'h11, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte");
        end

        i2c_stop();

        // New transaction with different valid address
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address in second transaction");
        end

        i2c_write_byte(8'h0A, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x0A in second transaction");
        end

        i2c_write_byte(8'h22, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte in second transaction");
        end

        i2c_stop();
        $display("Test 7 PASSED");

        // ============================================
        // Test 8: Out-of-range address followed by stop, then valid address
        // ============================================
        $display("Test 8: Out-of-range then valid address");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address");
        end

        i2c_write_byte(8'h20, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave should NOT have ACKed out-of-range address 0x20");
        end

        i2c_stop();

        // New transaction with valid address
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK its address after out-of-range");
        end

        i2c_write_byte(8'h07, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK valid address 0x07 after out-of-range");
        end

        i2c_write_byte(8'h33, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Slave did not ACK data byte after valid address");
        end

        i2c_stop();
        $display("Test 8 PASSED");

        // All tests passed
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end

endmodule
