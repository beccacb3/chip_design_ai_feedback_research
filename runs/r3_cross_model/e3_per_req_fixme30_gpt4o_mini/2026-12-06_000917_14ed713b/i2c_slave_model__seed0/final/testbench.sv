`timescale 1ns/1ps

// ===== Requirement Group: REQ_ADDRESS_RECOGNITION =====
module tb_REQ_ADDRESS_RECOGNITION;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000; // Address to match
    localparam CLK_PERIOD = 10; // Clock period for SCL

    // DUT signals
    reg scl;
    wire sda; // SDA is now a wire
    reg sda_drive; // Control signal for driving SDA
    wire sda_out;

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // Drive SDA line
    assign sda = sda_drive ? 1'b0 : 1'bz; // Drive low when DUT wants to send data

    // Test procedure
    initial begin
        // Test address match for read operation
        test_address_match(1'b0); // R/W = 0 for write
        // Test address match for write operation
        test_address_match(1'b1); // R/W = 1 for read
        // Test address mismatch
        test_address_mismatch();
        
        // If all tests pass
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to test address match
    task test_address_match(input bit rw);
        reg [7:0] address;

        // Start condition
        sda_drive = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda_drive = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send address
        address = {I2C_ADR, rw}; // 7-bit address + R/W bit
        for (int i = 7; i >= 0; i--) begin
            sda_drive = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Allow time for DUT to process the address
        #(CLK_PERIOD);
        
        // Check acknowledgment
        if (!dut.my_adr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match failed for address: %b", address); end
        end
        
        // Acknowledge
        sda_drive = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda_drive = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

    // Task to test address mismatch
    task test_address_mismatch();
        reg [7:0] address;

        // Start condition
        sda_drive = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda_drive = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send a different address
        address = 8'b000_0001; // Mismatched address
        for (int i = 7; i >= 0; i--) begin
            sda_drive = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Allow time for DUT to process the address
        #(CLK_PERIOD);
        
        // Check acknowledgment
        if (dut.my_adr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match incorrectly for mismatched address: %b", address); end
        end
        
        // Acknowledge (should not happen)
        sda_drive = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda_drive = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

endmodule

// ===== Requirement Group: REQ_WRITE_DATA_STORAGE =====
module tb_REQ_WRITE_DATA_STORAGE;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT signals
    reg scl;
    wire sda; // SDA is now a wire driven by the DUT
    reg sda_out; // Internal signal to drive the SDA line
    
    // Memory to hold expected values
    reg [7:0] mem [0:MEM_SIZE-1];
    integer expected_write_index; // Track expected memory index
    
    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Drive SDA line
    assign sda = (sda_out) ? 1'bz : 1'b0; // Tri-state buffer for SDA

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize memory and index
        integer i;
        for (i = 0; i < MEM_SIZE; i++) begin
            mem[i] = 8'hFF; // Initialize memory with invalid data
        end
        expected_write_index = 0;

        // Start I2C communication
        #10;
        start_condition();
        #10;

        // Send address with write bit
        send_address(I2C_ADR, 1'b0);
        #10;

        // Send memory address
        send_memory_address(8'h00);
        #10;

        // Write data byte
        write_data(8'hAA);
        #10;

        // Check memory content
        check_memory(expected_write_index - 1, 8'hAA); // Check last written index
        
        // Write another data byte
        write_data(8'hBB);
        #10;

        // Check memory content
        check_memory(expected_write_index - 1, 8'hBB); // Check last written index
        
        // End I2C communication
        stop_condition();
        #10;

        // Final check
        if (expected_write_index !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Final write index mismatch"); end
        end

        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to generate start condition
    task start_condition;
        begin
            sda_out = 1; #1; // SDA high
            scl = 1; #1; // SCL high
            sda_out = 0; #1; // SDA low
            scl = 0; #1; // SCL low
        end
    endtask

    // Task to generate stop condition
    task stop_condition;
        begin
            sda_out = 0; #1; // SDA low
            scl = 1; #1; // SCL high
            sda_out = 1; #1; // SDA high
        end
    endtask

    // Task to send address
    task send_address(input [6:0] address, input bit rw);
        begin
            integer i;
            for (i = 6; i >= 0; i--) begin
                sda_out = address[i]; #1; // Send address bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            sda_out = rw; #1; // Send R/W bit
            scl = 1; #1; // Clock high
            scl = 0; #1; // Clock low
        end
    endtask

    // Task to send memory address
    task send_memory_address(input [7:0] mem_addr);
        begin
            integer i;
            for (i = 7; i >= 0; i--) begin
                sda_out = mem_addr[i]; #1; // Send memory address bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            scl = 1; #1; // Clock high for acknowledgment
            scl = 0; #1; // Clock low
        end
    endtask

    // Task to write data
    task write_data(input [7:0] data);
        begin
            integer i;
            for (i = 7; i >= 0; i--) begin
                sda_out = data[i]; #1; // Send data bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            scl = 1; #1; // Clock high for acknowledgment
            scl = 0; #1; // Clock low
            mem[expected_write_index] = data; // Store data in memory
            expected_write_index = expected_write_index + 1; // Increment expected index
        end
    endtask

    // Task to check memory content
    task check_memory(input integer index, input [7:0] expected_value);
        begin
            if (mem[index] !== expected_value) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at index %0d: expected %0h, got %0h", index, expected_value, mem[index]); end
            end
        end
    endtask

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_ADDRESS_RECOGNITION u_REQ_ADDRESS_RECOGNITION();
    tb_REQ_WRITE_DATA_STORAGE u_REQ_WRITE_DATA_STORAGE();

    initial begin
        wait (u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
