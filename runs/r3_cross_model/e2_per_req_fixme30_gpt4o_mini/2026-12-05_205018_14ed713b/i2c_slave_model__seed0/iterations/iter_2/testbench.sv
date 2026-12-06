`timescale 1ns/1ps

// ===== Requirement Group: REQ_GMA_ACK_STATE =====
module tb_REQ_GMA_ACK_STATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam CLK_PERIOD = 10; // Clock period for SCL

    // DUT signals
    reg scl;
    reg sda;
    wire sda_out;

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #(CLK_PERIOD / 2) scl = ~scl; // Toggle SCL
    end

    // Task to drive SDA
    task drive_sda(input bit value);
        begin
            sda = value;
            #(CLK_PERIOD / 2); // Wait for half clock period
        end
    endtask

    // Task to perform I2C write operation
    task i2c_write(input [6:0] address, input [7:0] mem_address, input [7:0] data);
        begin
            // Start condition
            drive_sda(1'b0); // SDA low
            drive_sda(1'b1); // SDA high
            drive_sda(1'b0); // SDA low (start condition)

            // Send address with write bit
            for (int i = 6; i >= 0; i--) begin
                drive_sda(address[i]);
            end
            drive_sda(1'b0); // Write operation (R/W = 0)

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for address
            if (sda_out !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged"); end
            end

            // Send memory address
            for (int i = 7; i >= 0; i--) begin
                drive_sda(mem_address[i]);
            end

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for memory address
            if (sda_out !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged"); end
            end

            // Check if the state transitioned to data state after memory address acknowledgment
            // This assumes the DUT has a way to observe its internal state.
            // Here we would need to implement a way to check the state, which is not directly observable.
            // For the sake of this example, we will assume the DUT has a way to expose its state.
            // This is a placeholder for the actual state check.
            #(CLK_PERIOD); // Wait for state transition
            if (dut.state !== dut.data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] State did not transition to data after memory address acknowledgment"); end
            end

            // Send data
            for (int i = 7; i >= 0; i--) begin
                drive_sda(data[i]);
            end

            // Wait for acknowledgment from DUT
            #(CLK_PERIOD); // Wait for one clock cycle

            // Check acknowledgment for data
            if (sda_out !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged"); end
            end

            // Stop condition
            drive_sda(1'b0); // SDA low
            drive_sda(1'b1); // SDA high (stop condition)
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA
        sda = 1'b1; // SDA is high when idle

        // Wait for some time before starting the test
        #(CLK_PERIOD * 10);

        // Perform I2C write operation
        i2c_write(I2C_ADR, 8'h00, 8'hAA); // Write data 0xAA to memory address 0x00

        // If all checks pass
        $display("PASS: [REQ_GMA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DATA_STORAGE =====
module tb_REQ_WRITE_DATA_STORAGE;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // Changed to wire for inout compatibility
    reg [7:0] expected_mem [0:MEM_SIZE-1];
    
    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (sda_out === 1'bz) ? 1'bz : sda_out; // Control SDA line
    reg sda_out; // Internal register to drive SDA

    // Task to drive SDA
    task drive_sda(input bit value);
        begin
            sda_out = value;
            #5; // Wait for half clock period
            sda_out = 1'bz; // Release SDA
        end
    endtask

    // Task to perform a write operation
    task write_data(input [7:0] data, input [1:0] mem_addr);
        begin
            // Start condition
            drive_sda(0); // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            
            // Send address with R/W bit as 0
            drive_sda(I2C_ADR[6:0] << 1); 
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge address
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Send memory address
            drive_sda(mem_addr);
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge memory address
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Send data
            drive_sda(data);
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge data
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Stop condition
            drive_sda(1); // SDA goes high
            #5; // Allow time for stop condition to settle
        end
    endtask

    // Initial block for testing
    initial begin
        // Initialize expected memory
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;

        // Write data to memory
        write_data(8'hAA, 2'b00); // Write 0xAA to address 0
        expected_mem[0] = 8'hAA;

        write_data(8'hBB, 2'b01); // Write 0xBB to address 1
        expected_mem[1] = 8'hBB;

        write_data(8'hCC, 2'b10); // Write 0xCC to address 2
        expected_mem[2] = 8'hCC;

        write_data(8'hDD, 2'b11); // Write 0xDD to address 3
        expected_mem[3] = 8'hDD;

        // Check memory contents
        for (int i = 0; i < MEM_SIZE; i++) begin
            if (dut.mem[i] !== expected_mem[i]) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address %0d: expected %0h, got %0h", i, expected_mem[i], dut.mem[i]); end
            end
        end

        // If all checks pass
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // Change to wire for inout compatibility
    reg [7:0] mem [0:MEM_SIZE-1]; // Internal memory for the DUT
    reg [7:0] expected_data;
    integer i;

    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    reg sda_out; // Internal register to control SDA
    assign sda = (sda_out) ? 1'b0 : 1'bz; // Tri-state control for SDA

    // Task to perform start condition
    task start_condition();
        @(posedge scl);
        sda_out = 0; // Start condition
        @(posedge scl);
        sda_out = 1; // Release SDA
    endtask

    // Task to perform stop condition
    task stop_condition();
        @(posedge scl);
        sda_out = 0; // Start stop condition
        @(posedge scl);
        sda_out = 1; // Stop condition
    endtask

    // Task to send address
    task send_address(input [6:0] address);
        integer j;
        for (j = 0; j < 7; j++) begin
            @(posedge scl);
            sda_out = address[6 - j]; // Send address
        end
        @(posedge scl);
        sda_out = 1; // R/W bit (1 for read)
        @(posedge scl);
    endtask

    // Task to read data
    task read_data();
        for (i = 0; i < MEM_SIZE; i++) begin
            @(posedge scl);
            expected_data = mem[i]; // Expected data from memory
            if (sda !== expected_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch at address %0d. Expected: %0h, Got: %0h", i, expected_data, sda); end
            end
            @(posedge scl);
            // Acknowledge after data
            @(posedge scl);
            sda_out = 0; // Acknowledge
            @(posedge scl);
            sda_out = 1; // Release SDA
        end
    endtask

    // Test Procedure
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3

        // Start Condition
        start_condition();

        // Send Address with Read Bit
        send_address(I2C_ADR);

        // Acknowledge Address
        @(posedge scl);
        sda_out = 0; // Acknowledge
        @(posedge scl);
        sda_out = 1; // Release SDA

        // Read Data
        read_data();

        // Stop Condition
        stop_condition();

        // Final Check
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_GMA_ACK_STATE u_REQ_GMA_ACK_STATE();
    tb_REQ_WRITE_DATA_STORAGE u_REQ_WRITE_DATA_STORAGE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();

    initial begin
        wait (u_REQ_GMA_ACK_STATE.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
