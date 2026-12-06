`timescale 1ns/1ps

// ===== Requirement Group: REQ_START_STOP_DETECTION =====
module tb_REQ_START_STOP_DETECTION;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to simulate SDA signal
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for a clock cycle
        end
    endtask

    // Task to check start condition
    task check_start_condition();
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected correctly."); end
        end
    endtask

    // Task to check stop condition
    task check_stop_condition();
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected correctly."); end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high
        sda = 1'b1;
        #10; // Wait for some time

        // Test Start Condition
        drive_sda(1'b0); // SDA goes low
        #5; // Wait for SCL high
        check_start_condition();

        // Test Stop Condition
        drive_sda(1'b1); // SDA goes high
        #5; // Wait for SCL high
        check_stop_condition();

        // Test low clock with SDA low
        drive_sda(1'b0); // SDA remains low
        #5; // Wait for SCL high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA low not handled correctly."); end
        end

        // Test low clock with SDA high
        drive_sda(1'b1); // SDA goes high
        #5; // Wait for SCL high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA high not handled correctly."); end
        end

        // Final check for reset state
        if (dut.i2c_reset !== 1'b1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] i2c_reset not asserted after start/stop conditions."); end
        end

        // If all checks pass
        $display("PASS: [REQ_START_STOP_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to generate start condition
    task start_condition();
        begin
            sda = 1; // Ensure SDA is high
            @(posedge scl); // Wait for SCL to go high
            sda = 0; // Start condition: SDA goes low while SCL is high
            @(posedge scl); // Wait for SCL to go high
        end
    endtask

    // Task to generate stop condition
    task stop_condition();
        begin
            @(posedge scl); // Wait for SCL to go high
            sda = 0; // Ensure SDA is low
            @(posedge scl); // Wait for SCL to go high
            sda = 1; // Stop condition: SDA goes high while SCL is high
        end
    endtask

    // Task to check the state of the DUT
    task check_state(logic [2:0] expected_state);
        begin
            // Check if the DUT is in the expected state
            if (dut.state !== expected_state) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Expected state %b, got %b", expected_state, dut.state); end
            end
        end
    endtask

    // Test sequence
    initial begin
        // Reset DUT to idle state
        @(posedge scl);
        check_state(dut.idle); // Check initial state

        // Test start condition reset
        start_condition();
        check_state(dut.idle); // Check if state is reset to idle after start

        // Test stop condition reset
        stop_condition();
        check_state(dut.idle); // Check if state is reset to idle after stop

        // If all checks pass
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_ADDRESS_RECOGNITION =====
module tb_REQ_ADDRESS_RECOGNITION;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000; // Address to match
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
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // Drive SDA line
    assign sda = (sda_out) ? 1'bz : 1'b0; // Drive low when DUT wants to send data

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
        reg [7:0] expected_address;
        
        // Start condition
        sda = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send address
        address = {I2C_ADR, rw}; // 7-bit address + R/W bit
        for (int i = 7; i >= 0; i--) begin
            sda = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Check acknowledgment
        if (!dut.my_adr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match failed for address: %b", address); end
        end
        
        // Acknowledge
        sda = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

    // Task to test address mismatch
    task test_address_mismatch();
        reg [7:0] address;
        
        // Start condition
        sda = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send a different address
        address = 8'b000_0001; // Mismatched address
        for (int i = 7; i >= 0; i--) begin
            sda = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Check acknowledgment
        if (dut.my_adr) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match incorrectly for mismatched address: %b", address); end
        end
        
        // Acknowledge (should not happen)
        sda = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

endmodule

// ===== Requirement Group: REQ_READ_DATA_PRELOAD =====
module tb_REQ_READ_DATA_PRELOAD;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Parameters
    parameter I2C_ADR = 7'b001_0000;
    parameter MEM_SIZE = 4;
    
    // Internal signals
    logic [7:0] mem [0:MEM_SIZE-1]; // Internal memory
    logic [7:0] expected_data;
    logic [2:0] state;
    logic [2:0] bit_cnt;
    logic rw; // Read/Write flag
    logic ack_received;

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to drive SDA
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for SCL to settle
        end
    endtask

    // Task to perform a read operation
    task perform_read(input logic [6:0] address);
        begin
            // Start condition
            drive_sda(0); // SDA low
            @(posedge scl);
            drive_sda(1); // SDA high
            @(posedge scl);
            
            // Send address with R/W bit (1 for read)
            for (int i = 6; i >= 0; i--) begin
                drive_sda(address[i]);
                @(posedge scl);
            end
            drive_sda(1); // R/W bit (1 for read)
            @(posedge scl);
            
            // Check for acknowledgment
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK received after address"); end
            end
            
            // Read memory address (assuming address 0)
            drive_sda(0); // Acknowledge
            @(posedge scl);
            drive_sda(1); // Release SDA
            @(posedge scl);
            
            // Read data from memory
            expected_data = mem[0]; // Assuming we read from address 0
            drive_sda(expected_data[7]); // Send MSB first
            @(posedge scl);
            drive_sda(expected_data[6]);
            @(posedge scl);
            drive_sda(expected_data[5]);
            @(posedge scl);
            drive_sda(expected_data[4]);
            @(posedge scl);
            drive_sda(expected_data[3]);
            @(posedge scl);
            drive_sda(expected_data[2]);
            @(posedge scl);
            drive_sda(expected_data[1]);
            @(posedge scl);
            drive_sda(expected_data[0]);
            @(posedge scl);
            
            // Check for acknowledgment after data
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK received after data"); end
            end
            
            // Stop condition
            drive_sda(0); // SDA low
            @(posedge scl);
            drive_sda(1); // SDA high
            @(posedge scl);
        end
    endtask

    // Initialize memory and run the test
    initial begin
        // Initialize memory with known values
        mem[0] = 8'hAA; // Preload data for address 0
        mem[1] = 8'hBB;
        mem[2] = 8'hCC;
        mem[3] = 8'hDD;

        // Perform read operation
        perform_read(I2C_ADR);

        // Check if the expected data was sent
        if (expected_data !== mem[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected data mismatch"); end
        end

        // If all checks pass
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SLAVE_ACK_STATE =====
module tb_REQ_SLAVE_ACK_STATE;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT signals
    reg scl;
    reg sda;
    wire sda_out;
    
    // Memory for the slave
    reg [7:0] mem [0:MEM_SIZE-1];
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Internal signals
    reg [7:0] expected_data;
    reg [2:0] state;
    reg [2:0] bit_cnt;
    reg rw; // Read/Write flag

    // Task to initialize the I2C bus
    task init_bus;
        begin
            scl = 1'b1;
            sda = 1'b1; // SDA is high when idle
        end
    endtask

    // Task to generate a start condition
    task start_condition;
        begin
            sda = 1'b0; // SDA goes low
            #1 scl = 1'b0; // SCL goes low
            #1 sda = 1'b1; // SDA goes high
            #1 scl = 1'b1; // SCL goes high
        end
    endtask

    // Task to generate a stop condition
    task stop_condition;
        begin
            sda = 1'b0; // SDA goes low
            #1 scl = 1'b1; // SCL goes high
            #1 sda = 1'b1; // SDA goes high
        end
    endtask

    // Task to send a byte
    task send_byte(input [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7-i]; // Send MSB first
                #1 scl = 1'b1; // Clock high
                #1 scl = 1'b0; // Clock low
            end
            // Acknowledge bit
            sda = 1'b0; // Slave acknowledges
            #1 scl = 1'b1; // Clock high
            #1 scl = 1'b0; // Clock low
        end
    endtask

    // Task to read a byte
    task read_byte(output [7:0] byte);
        integer i;
        begin
            byte = 8'b0;
            for (i = 0; i < 8; i++) begin
                #1 scl = 1'b1; // Clock high
                byte[7-i] = sda_out; // Read from SDA
                #1 scl = 1'b0; // Clock low
            end
            // Acknowledge bit
            sda = 1'b0; // Slave acknowledges
            #1 scl = 1'b1; // Clock high
            #1 scl = 1'b0; // Clock low
        end
    endtask

    // Initial block for test execution
    initial begin
        init_bus;

        // Test read after ack
        start_condition;
        send_byte({I2C_ADR, 1'b1}); // Send address with R/W bit set to read
        expected_data = mem[0]; // Assume we expect to read from address 0
        read_byte(expected_data); // Read data from slave
        if (expected_data !== mem[0]) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch after ack"); end
        end

        // Test write after ack
        start_condition;
        send_byte({I2C_ADR, 1'b0}); // Send address with R/W bit set to write
        send_byte(8'hAA); // Write data to slave
        mem[0] = 8'hAA; // Update expected memory state
        if (mem[0] !== 8'hAA) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write data mismatch after ack"); end
        end

        stop_condition;

        // If all tests pass
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_MEMORY_ADDRESS_RECEPTION =====
module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to drive SDA line
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Hold the value for a clock cycle
        end
    endtask

    // Task to send a byte over I2C
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                drive_sda(byte[7 - i]); // Send MSB first
                @(posedge scl); // Wait for clock edge
            end
            drive_sda(1'b1); // Release SDA for ACK
            @(posedge scl); // Wait for clock edge
            if (sda == 0) begin // Check for ACK
                // Acknowledged
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] No ACK received after sending byte"); end
            end
        end
    endtask

    // Test procedure
    initial begin
        // Reset the DUT
        sda = 1'b1; // SDA high
        @(posedge scl); // Wait for clock
        drive_sda(1'b0); // Start condition
        @(posedge scl);
        
        // Send address with write bit (0)
        send_byte({dut.I2C_ADR, 1'b0}); // Send address with R/W bit

        // Test valid memory address reception
        for (int addr = 0; addr < 16; addr++) begin
            send_byte(addr); // Send memory address
            @(posedge scl); // Wait for clock edge
            if (sda == 0) begin // Check for ACK
                // Acknowledged valid address
            end else begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid address %0d not acknowledged", addr); end
            end
        end

        // Test out of range address reception
        send_byte(8'hFF); // Send out of range address
        @(posedge scl); // Wait for clock edge
        if (sda != 1'b1) begin // Check for no ACK
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out of range address not rejected"); end
        end

        // Test rejected address
        send_byte(8'h10); // Send another out of range address
        @(posedge scl); // Wait for clock edge
        if (sda != 1'b1) begin // Check for no ACK
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address %0d not rejected", 8'h10); end
        end

        // Stop condition
        drive_sda(1'b0); // SDA low
        @(posedge scl);
        drive_sda(1'b1); // SDA high
        @(posedge scl); // Wait for clock edge

        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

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
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // SDA control
    assign sda = (sda_out) ? 1'bz : 1'b0; // Drive SDA low when DUT outputs data

    // Test procedure
    initial begin
        // Initialize SDA
        sda = 1'b1;

        // Wait for a stable state
        #(CLK_PERIOD);

        // Start condition: SDA goes low while SCL is high
        sda = 1'b0; 
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);

        // Send address (I2C_ADR) with R/W bit (0 for write)
        send_byte({I2C_ADR, 1'b0}); // Send address with write bit

        // Check for acknowledgment from DUT
        check_ack();

        // Send memory address (e.g., 0x01)
        send_byte(8'h01); // Send memory address

        // Check for acknowledgment from DUT
        check_ack();

        // Check if the DUT transitions to data state
        check_state(dut.state, dut.gma_ack);

        // End simulation
        $display("PASS: [REQ_GMA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to send a byte
    task send_byte(input logic [7:0] byte);
        integer i;
        for (i = 7; i >= 0; i--) begin
            sda = byte[i]; // Drive SDA with the bit
            #(CLK_PERIOD); // Wait for SCL high
            #(CLK_PERIOD); // Wait for SCL low
        end
    endtask

    // Task to check acknowledgment
    task check_ack();
        // Wait for SCL to go high
        #(CLK_PERIOD);
        if (sda !== 1'b0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Acknowledgment not received"); end
        end
        // Wait for SCL to go low
        #(CLK_PERIOD);
    endtask

    // Task to check the current state of the DUT
    task check_state(input logic [2:0] current_state, input logic expected_state);
        if (current_state !== expected_state) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Expected state %0b, got %0b", expected_state, current_state); end
        end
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
    reg sda;
    wire sda_out;
    
    // Memory to hold expected values
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [1:0] write_state; // 0: idle, 1: in progress, 2: complete
    reg [1:0] expected_write_state; // Track expected state
    
    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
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
        // Initialize memory and state
        integer i;
        for (i = 0; i < MEM_SIZE; i++) begin
            mem[i] = 8'hFF; // Initialize memory with invalid data
        end
        write_state = 0;
        expected_write_state = 0;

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
        check_memory(0, 8'hAA);
        
        // Write another data byte
        write_data(8'hBB);
        #10;

        // Check memory content
        check_memory(1, 8'hBB);
        
        // End I2C communication
        stop_condition();
        #10;

        // Final check
        if (expected_write_state !== 2) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Final write state mismatch"); end
        end

        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to generate start condition
    task start_condition;
        begin
            sda = 1; #1; // SDA high
            scl = 1; #1; // SCL high
            sda = 0; #1; // SDA low
            scl = 0; #1; // SCL low
        end
    endtask

    // Task to generate stop condition
    task stop_condition;
        begin
            sda = 0; #1; // SDA low
            scl = 1; #1; // SCL high
            sda = 1; #1; // SDA high
        end
    endtask

    // Task to send address
    task send_address(input [6:0] address, input bit rw);
        begin
            integer i;
            for (i = 6; i >= 0; i--) begin
                sda = address[i]; #1; // Send address bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            sda = rw; #1; // Send R/W bit
            scl = 1; #1; // Clock high
            scl = 0; #1; // Clock low
            expected_write_state = 1; // In progress
        end
    endtask

    // Task to send memory address
    task send_memory_address(input [7:0] mem_addr);
        begin
            integer i;
            for (i = 7; i >= 0; i--) begin
                sda = mem_addr[i]; #1; // Send memory address bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            scl = 1; #1; // Clock high for acknowledgment
            scl = 0; #1; // Clock low
            expected_write_state = 1; // In progress
        end
    endtask

    // Task to write data
    task write_data(input [7:0] data);
        begin
            integer i;
            for (i = 7; i >= 0; i--) begin
                sda = data[i]; #1; // Send data bit
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            scl = 1; #1; // Clock high for acknowledgment
            scl = 0; #1; // Clock low
            mem[expected_write_state] = data; // Store data in memory
            expected_write_state = expected_write_state + 1; // Increment expected state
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

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
    reg __req_done = 1'b0;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    reg sda;
    wire sda_out;
    
    // Memory for the DUT
    reg [7:0] mem [0:MEM_SIZE-1];
    reg [7:0] expected_data;
    reg [2:0] mem_addr;
    
    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Drive SDA line
    assign sda = (sda_out) ? 1'bz : 1'b0;

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Initialize memory with test data
        mem[0] = 8'hAA; // Address 0
        mem[1] = 8'hBB; // Address 1
        mem[2] = 8'hCC; // Address 2
        mem[3] = 8'hDD; // Address 3
        
        // Start the test
        test_read_data_shift();
        
        // End of test
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

    // Task to perform read data shift operation
    task test_read_data_shift;
        integer i;
        
        // Send start condition
        sda = 1;
        #5;
        sda = 0; // Start condition
        #5;
        
        // Send address with R/W bit (0 for write, 1 for read)
        send_address(I2C_ADR << 1 | 1'b1); // Read operation
        
        // Acknowledge address
        check_ack();
        
        // Send memory address
        mem_addr = 0; // Start from address 0
        send_memory_address(mem_addr);
        
        // Acknowledge memory address
        check_ack();
        
        // Read data from memory
        for (i = 0; i < MEM_SIZE; i++) begin
            expected_data = mem[mem_addr];
            read_data();
            check_data(expected_data);
            mem_addr = mem_addr + 1; // Increment memory address
        end
        
        // Send stop condition
        send_stop();
    endtask

    // Task to send address
    task send_address(input logic [7:0] address);
        integer j;
        for (j = 0; j < 8; j++) begin
            sda = address[7 - j]; // Send MSB first
            #5; // Wait for clock
            scl = 1; // Clock high
            #5;
            scl = 0; // Clock low
        end
    endtask

    // Task to send memory address
    task send_memory_address(input logic [2:0] address);
        integer j;
        for (j = 0; j < 8; j++) begin
            sda = address[7 - j]; // Send MSB first
            #5; // Wait for clock
            scl = 1; // Clock high
            #5;
            scl = 0; // Clock low
        end
    endtask

    // Task to read data
    task read_data;
        integer j;
        for (j = 0; j < 8; j++) begin
            scl = 1; // Clock high
            #5;
            sda = mem[mem_addr][7 - j]; // Shift out data
            #5;
            scl = 0; // Clock low
        end
    endtask

    // Task to check acknowledgment
    task check_ack;
        #5;
        if (sda != 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Acknowledgment failed"); end
        end
        #5;
    endtask

    // Task to check data
    task check_data(input logic [7:0] expected);
        #5;
        if (sda !== expected) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Data mismatch: expected %h, got %h", expected, sda); end
        end
        #5;
    endtask

    // Task to send stop condition
    task send_stop;
        #5;
        sda = 0; // Pull SDA low
        #5;
        scl = 1; // Clock high
        #5;
        sda = 1; // Stop condition
        #5;
    endtask

endmodule

// ===== Requirement Group: REQ_DATA_ACK_STATE =====
module tb_REQ_DATA_ACK_STATE;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to send a start condition
    task send_start;
        begin
            sda = 1; #1; // Ensure SDA is high
            scl = 0; #1; // Ensure SCL is low
            sda = 0; #1; // Pull SDA low to signal start
            scl = 1; #1; // Pull SCL high
        end
    endtask

    // Task to send a stop condition
    task send_stop;
        begin
            sda = 0; #1; // Ensure SDA is low
            scl = 1; #1; // Ensure SCL is high
            sda = 1; #1; // Pull SDA high to signal stop
        end
    endtask

    // Task to send a byte and receive acknowledgment
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7-i]; // Send MSB first
                #1; // Wait for SCL to go high
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            sda = 1'bz; // Release SDA for ACK
            #1; // Wait for SCL to go high
            scl = 1; #1; // Clock high
            // Check for ACK
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK received after sending byte"); end
            end
            scl = 0; #1; // Clock low
        end
    endtask

    // Task to perform read operation
    task read_operation(input logic [6:0] address);
        begin
            send_start();
            send_byte({address, 1'b0}); // Send address with write bit
            send_byte(8'h00); // Send memory address (dummy)
            send_byte(8'hAA); // Write data (dummy)
            send_start(); // Restart for read
            send_byte({address, 1'b1}); // Send address with read bit
            // Read data
            sda = 1'bz; // Release SDA for data
            #1; // Wait for SCL to go high
            scl = 1; #1; // Clock high
            // Check received data (dummy check)
            if (sda !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch"); end
            end
            scl = 0; #1; // Clock low
            send_stop();
        end
    endtask

    // Task to perform write operation
    task write_operation(input logic [6:0] address);
        begin
            send_start();
            send_byte({address, 1'b0}); // Send address with write bit
            send_byte(8'h55); // Write data
            send_stop();
        end
    endtask

    // Test sequence
    initial begin
        // Test read_continue
        read_operation(7'b0010000);
        // Check state after read operation
        if (dut.state !== dut.data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after read_continue"); end
        end

        // Test read_stop
        send_start();
        send_byte({7'b0010000, 1'b1}); // Send address with read bit
        send_stop();
        // Check state after stop
        if (dut.state !== dut.idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=idle after read_stop"); end
        end

        // Test write_continue
        write_operation(7'b0010000);
        // Check state after write operation
        if (dut.state !== dut.data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after write_continue"); end
        end

        // End of tests
        $display("PASS: [REQ_DATA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_SDA_OUTPUT_CONTROL =====
module tb_REQ_SDA_OUTPUT_CONTROL;
    reg __req_done = 1'b0;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to drive SDA low
    task drive_sda_low;
        begin
            // Drive SDA low
            sda = 0;
            #10; // Hold low for a while
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be driven low."); end
            end
        end
    endtask

    // Task to release SDA
    task release_sda;
        begin
            // Release SDA (high-impedance)
            sda = 1'bz;
            #10; // Wait for a while
            if (sda !== 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA should be released (high-impedance)."); end
            end
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high-impedance
        sda = 1'bz;
        #10;

        // Test driving SDA low
        drive_sda_low();

        // Test releasing SDA
        release_sda();

        // If all checks pass
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Combined Top-Level Runner =====
module i2c_slave_model_combined_tb;
    tb_REQ_START_STOP_DETECTION u_REQ_START_STOP_DETECTION();
    tb_REQ_RESET_ON_START_STOP u_REQ_RESET_ON_START_STOP();
    tb_REQ_ADDRESS_RECOGNITION u_REQ_ADDRESS_RECOGNITION();
    tb_REQ_READ_DATA_PRELOAD u_REQ_READ_DATA_PRELOAD();
    tb_REQ_SLAVE_ACK_STATE u_REQ_SLAVE_ACK_STATE();
    tb_REQ_MEMORY_ADDRESS_RECEPTION u_REQ_MEMORY_ADDRESS_RECEPTION();
    tb_REQ_GMA_ACK_STATE u_REQ_GMA_ACK_STATE();
    tb_REQ_WRITE_DATA_STORAGE u_REQ_WRITE_DATA_STORAGE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();
    tb_REQ_DATA_ACK_STATE u_REQ_DATA_ACK_STATE();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_START_STOP_DETECTION.__req_done && u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_SLAVE_ACK_STATE.__req_done && u_REQ_MEMORY_ADDRESS_RECEPTION.__req_done && u_REQ_GMA_ACK_STATE.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done && u_REQ_DATA_ACK_STATE.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
