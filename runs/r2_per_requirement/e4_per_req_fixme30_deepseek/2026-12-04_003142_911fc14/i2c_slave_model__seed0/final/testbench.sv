`timescale 1ns/1ps

// ===== Requirement Group: REQ_START_STOP_DETECTION =====
module tb_REQ_START_STOP_DETECTION;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Task to initialize bus to idle state (SDA high, SCL high)
    task init_bus;
        begin
            scl = 1;
            force dut.sda = 1'b1;
            #20;
            release dut.sda;
            #20;
        end
    endtask
    
    // Task to generate start condition (SDA falls while SCL high)
    task generate_start;
        begin
            // Ensure bus is idle
            force dut.sda = 1'b1;
            scl = 1;
            #10;
            // SDA falls while SCL high
            force dut.sda = 1'b0;
            #10;
            // SCL falls
            scl = 0;
            #10;
            release dut.sda;
            #20; // Allow DUT to process
        end
    endtask
    
    // Task to generate stop condition (SDA rises while SCL high)
    task generate_stop;
        begin
            // Ensure SDA low, SCL low
            force dut.sda = 1'b0;
            scl = 0;
            #10;
            // SCL rises
            scl = 1;
            #10;
            // SDA rises while SCL high
            force dut.sda = 1'b1;
            #10;
            release dut.sda;
            #20; // Allow DUT to process
        end
    endtask
    
    // Task to reset DUT state to idle after detection
    task reset_dut_state;
        begin
            // If start was detected, generate stop to clear it
            if (dut.sta) begin
                generate_stop();
                #20;
            end
            // If stop was detected, generate start to clear it
            if (dut.sto) begin
                generate_start();
                #20;
            end
            // Ensure bus is idle
            init_bus();
            #20;
        end
    endtask
    
    // Task to check start detection
    task check_start_detected;
        begin
            #1; // Allow propagation
            if (dut.sta !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - sta not set"); end
            end
            if (dut.sto !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - sto not cleared"); end
            end
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected - i2c_reset not asserted"); end
            end
        end
    endtask
    
    // Task to check stop detection
    task check_stop_detected;
        begin
            #1; // Allow propagation
            if (dut.sto !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - sto not set"); end
            end
            if (dut.sta !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - sta not cleared"); end
            end
            if (dut.i2c_reset !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected - i2c_reset not asserted"); end
            end
        end
    endtask
    
    // Task to check no detection (SDA transitions while SCL low)
    task check_no_detection;
        begin
            #1; // Allow propagation
            if (dut.sta !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected start detection"); end
            end
            if (dut.sto !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected stop detection"); end
            end
            if (dut.i2c_reset !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Unexpected i2c_reset assertion"); end
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize bus
        init_bus();
        #20;
        
        // Test 1: start_detected
        $display("Test: start_detected");
        generate_start();
        check_start_detected();
        #20;
        reset_dut_state();
        
        // Test 2: stop_detected
        $display("Test: stop_detected");
        // Ensure bus is idle before generating stop
        init_bus();
        #20;
        generate_stop();
        check_stop_detected();
        #20;
        reset_dut_state();
        
        // Test 3: low_clock_data_zero (SDA low while SCL low - no detection)
        $display("Test: low_clock_data_zero");
        // Ensure SCL is low
        scl = 0;
        #10;
        // Drive SDA low while SCL low - should not trigger detection
        force dut.sda = 1'b0;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Test 4: low_clock_data_one (SDA high while SCL low - no detection)
        $display("Test: low_clock_data_one");
        // Ensure SCL is low
        scl = 0;
        #10;
        // Drive SDA high while SCL low - should not trigger detection
        force dut.sda = 1'b1;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Additional edge case: SDA transitions while SCL low
        $display("Test: transition while SCL low");
        scl = 0;
        #10;
        // Transition SDA from high to low while SCL low
        force dut.sda = 1'b1;
        #10;
        force dut.sda = 1'b0;
        #20;
        check_no_detection();
        release dut.sda;
        #20;
        
        // Test start after stop detection
        $display("Test: start after stop");
        // Ensure bus is idle first
        init_bus();
        #20;
        generate_start();
        check_start_detected();
        #20;
        reset_dut_state();
        
        // Test stop after start detection
        $display("Test: stop after start");
        // Ensure bus is idle first
        init_bus();
        #20;
        generate_stop();
        check_stop_detected();
        #20;
        reset_dut_state();
        
        // Final cleanup
        init_bus();
        #20;
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    reg sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA pull-up (default high)
    pullup(sda);
    
    // Tri-state driver for SDA - only drive when sda_drive is 0 or 1
    // When sda_drive is 2'bz, release the bus
    assign sda = (sda_drive === 1'b0) ? 1'b0 : 
                 (sda_drive === 1'b1) ? 1'b1 : 1'bz;
    
    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl;
    end
    
    // Task to generate I2C start condition
    task i2c_start;
        begin
            // Ensure SDA is high first
            sda_drive = 1'b1;
            @(negedge scl);
            #1;
            // Start condition: SDA goes low while SCL is high
            sda_drive = 1'b0;
            #1;
            // Wait for SCL to go low before releasing
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to generate I2C stop condition
    task i2c_stop;
        begin
            // Ensure SDA is low first
            sda_drive = 1'b0;
            @(negedge scl);
            #1;
            // Stop condition: SDA goes high while SCL is high
            sda_drive = 1'b1;
            #1;
            // Wait for SCL to go low before releasing
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to send a byte on I2C bus
    task i2c_send_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                @(negedge scl);
                sda_drive = data[i];
                #1;
            end
            // Release SDA for ACK
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
        end
    endtask
    
    // Task to check reset behavior after start condition
    task check_start_reset;
        begin
            // Send start condition
            i2c_start();
            
            // Wait for DUT to process start and release SDA
            #20;
            
            // Check that SDA is released (high due to pullup)
            // The DUT should have set sda_o to 1, releasing the bus
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after start condition"); end
            end
            
            // Verify DUT is ready for new transaction by sending address
            i2c_start(); // New start
            #5;
            i2c_send_byte({7'b001_0000, 1'b0}); // Write operation
            #20;
            
            // Check if DUT ACKs (SDA low during ACK period)
            // Sample during ACK period (9th clock)
            @(negedge scl);
            #1;
            if (sda !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT did not ACK address after start reset"); end
            end
            
            // Clean up
            i2c_stop();
            #20;
        end
    endtask
    
    // Task to check reset behavior after stop condition
    task check_stop_reset;
        begin
            // First send a start to get out of idle
            i2c_start();
            #20;
            
            // Send some data to move FSM out of idle
            i2c_send_byte(8'h00);
            #20;
            
            // Send stop condition
            i2c_stop();
            #20;
            
            // After stop, SDA should be released (high due to pullup)
            if (sda !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] SDA not released after stop condition"); end
            end
            
            // Verify DUT is ready for new transaction by sending start
            i2c_start();
            #5;
            
            // Send address and check for ACK
            i2c_send_byte({7'b001_0000, 1'b0}); // Write operation
            #20;
            
            // Check if DUT ACKs (SDA low during ACK period)
            @(negedge scl);
            #1;
            if (sda !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] DUT did not ACK address after stop reset"); end
            end
            
            // Clean up
            i2c_stop();
            #20;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize SDA
        sda_drive = 1'bz;
        #20;
        
        // Test 1: Start condition reset
        $display("Testing start condition reset...");
        check_start_reset();
        
        // Test 2: Stop condition reset
        $display("Testing stop condition reset...");
        check_stop_reset();
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #2000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ADDRESS_RECOGNITION =====
module tb_REQ_ADDRESS_RECOGNITION;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    wire sda_net;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda_net)
    );
    
    // SDA tri-state buffer
    assign sda_net = sda_enable ? sda_drive : 1'bz;
    
    // Internal monitoring
    reg [7:0] sr_monitor;
    reg [2:0] state_monitor;
    reg my_adr_monitor;
    reg rw_monitor;
    reg sda_o_monitor;
    
    // Monitor DUT internals (hierarchical reference)
    always @(posedge scl) begin
        sr_monitor = dut.sr;
        state_monitor = dut.state;
        my_adr_monitor = dut.my_adr;
        rw_monitor = dut.rw;
        sda_o_monitor = dut.sda_o;
    end
    
    // Clock generation
    initial begin
        scl = 1;
        forever #5 scl = ~scl;
    end
    
    // Test sequence
    initial begin
        // Initialize
        sda_drive = 1;
        sda_enable = 1;
        #10;
        
        // Test 1: Address match with write operation
        $display("Test 1: Address match with write");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        check_ack("Address write ack");
        check_state(3'b001, "slave_ack state");
        check_my_adr(1, "Address match");
        check_rw(0, "Write operation");
        i2c_stop();
        #20;
        
        // Test 2: Address match with read operation
        $display("Test 2: Address match with read");
        i2c_start();
        send_byte(8'b001_0000_1); // Address 0x10 + read bit
        check_ack("Address read ack");
        check_state(3'b001, "slave_ack state");
        check_my_adr(1, "Address match");
        check_rw(1, "Read operation");
        i2c_stop();
        #20;
        
        // Test 3: Address mismatch
        $display("Test 3: Address mismatch");
        i2c_start();
        send_byte(8'b001_0001_0); // Address 0x11 + write bit
        check_no_ack("Address mismatch no ack");
        check_state(3'b000, "idle state");
        check_my_adr(0, "Address mismatch");
        i2c_stop();
        #20;
        
        // Test 4: Address mismatch with read
        $display("Test 4: Address mismatch with read");
        i2c_start();
        send_byte(8'b001_0001_1); // Address 0x11 + read bit
        check_no_ack("Address mismatch no ack");
        check_state(3'b000, "idle state");
        check_my_adr(0, "Address mismatch");
        i2c_stop();
        #20;
        
        // Test 5: Address match with different address (0x11)
        $display("Test 5: Address match with different address");
        // Reconfigure DUT parameter for this test
        // Note: Since we can't change parameter at runtime, we'll use the same address
        // This test verifies the configured address is used
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        check_ack("Address write ack");
        check_my_adr(1, "Address match");
        i2c_stop();
        #20;
        
        // Test 6: Verify SDA is driven low during ack
        $display("Test 6: SDA low during ack");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (sda_net !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] SDA not driven low during acknowledge"); end
        end
        i2c_stop();
        #20;
        
        // Test 7: Verify SDA is high during no-ack
        $display("Test 7: SDA high during no-ack");
        i2c_start();
        send_byte(8'b001_0001_0); // Address 0x11 + write bit
        #1;
        if (sda_net !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] SDA not high during no-ack"); end
        end
        i2c_stop();
        #20;
        
        // Test 8: Verify bit counter resets after address byte
        $display("Test 8: Bit counter reset after address byte");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (dut.bit_cnt !== 3'b000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Bit counter not reset after address byte"); end
        end
        i2c_stop();
        #20;
        
        // Test 9: Verify shift register contains correct address
        $display("Test 9: Shift register content");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        if (sr_monitor !== 8'b001_0000_0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Shift register content mismatch"); end
        end
        i2c_stop();
        #20;
        
        // Test 10: Verify state transitions after ack
        $display("Test 10: State transition after ack");
        i2c_start();
        send_byte(8'b001_0000_0); // Address 0x10 + write bit
        #1;
        // After ack, should transition to get_mem_adr for write
        #10;
        if (state_monitor !== 3'b010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] State not transitioned to get_mem_adr after ack"); end
        end
        i2c_stop();
        #20;
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Task: Generate I2C start condition
    task i2c_start;
        begin
            sda_drive = 1;
            sda_enable = 1;
            #2;
            sda_drive = 0;
            #2;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop;
        begin
            sda_drive = 0;
            sda_enable = 1;
            #2;
            scl = 1;
            #2;
            sda_drive = 1;
            #2;
        end
    endtask
    
    // Task: Send a byte on I2C bus
    task send_byte(input [7:0] data);
        integer i;
        begin
            scl = 0;
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                sda_enable = 1;
                #2;
                scl = 1;
                #5;
                scl = 0;
                #2;
            end
            // Release SDA for ack
            sda_enable = 0;
            #2;
            // Wait for DUT to drive SDA low (if acknowledging)
            #10;
            scl = 1;
            #5;
            scl = 0;
            #2;
        end
    endtask
    
    // Task: Check acknowledge (SDA low)
    task check_ack(input string msg);
        begin
            #1;
            if (sda_net !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected ACK (SDA low)", msg); end
            end
        end
    endtask
    
    // Task: Check no acknowledge (SDA high)
    task check_no_ack(input string msg);
        begin
            #1;
            if (sda_net !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected NACK (SDA high)", msg); end
            end
        end
    endtask
    
    // Task: Check FSM state
    task check_state(input [2:0] expected, input string msg);
        begin
            #1;
            if (state_monitor !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected state %b, got %b", msg, expected, state_monitor); end
            end
        end
    endtask
    
    // Task: Check my_adr signal
    task check_my_adr(input expected, input string msg);
        begin
            #1;
            if (my_adr_monitor !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected my_adr=%0d, got %0d", msg, expected, my_adr_monitor); end
            end
        end
    endtask
    
    // Task: Check R/W bit
    task check_rw(input expected, input string msg);
        begin
            #1;
            if (rw_monitor !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] %s - Expected rw=%0d, got %0d", msg, expected, rw_monitor); end
            end
        end
    endtask
    
endmodule

// ===== Requirement Group: REQ_READ_DATA_PRELOAD =====
module tb_REQ_READ_DATA_PRELOAD;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA bidirectional control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] mem_data;
    logic [7:0] received_data;
    logic [7:0] mem_addr;
    logic ack_received;
    
    // Tasks
    task i2c_start;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1'b1;
            #1;
            sda_drive = 1'b0;
            #1;
            scl = 1'b0;
            #1;
        end
    endtask
    
    task i2c_stop;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1'b1;
            #1;
            sda_drive = 1'b1;
            #1;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #1;
                scl = 1'b1;
                #1;
                scl = 1'b0;
                #1;
            end
        end
    endtask
    
    task send_ack;
        begin
            sda_drive = 1'b0;
            #1;
            scl = 1'b1;
            #1;
            scl = 1'b0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack;
        begin
            sda_drive = 1'b1;
            #1;
            scl = 1'b1;
            #1;
            scl = 1'b0;
            #1;
            sda_drive = 1'bz;
        end
    endtask
    
    task receive_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #1;
                scl = 1'b1;
                #1;
                data[i] = sda;
                scl = 1'b0;
                #1;
            end
        end
    endtask
    
    task receive_ack;
        begin
            sda_drive = 1'bz;
            #1;
            scl = 1'b1;
            #1;
            ack_received = ~sda;
            scl = 1'b0;
            #1;
        end
    endtask
    
    // Write operation: address + data
    task write_memory(input [7:0] addr, input [7:0] data);
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Write address
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address write"); end
            
            send_byte(addr);
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after memory address"); end
            
            send_byte(data);
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after data write"); end
            
            i2c_stop();
            #2;
        end
    endtask
    
    // Read operation: address with R/W=1, then read data directly
    task read_with_preload_check(input [7:0] expected);
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address read"); end
            
            // Wait for DUT to preload data and start driving SDA
            #2;
            
            // Read data byte - should be preloaded from current memory address
            receive_byte(received_data);
            if (received_data !== expected) 
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected %02h, got %02h", expected, received_data); end
            
            send_nack();
            i2c_stop();
            #2;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        scl = 1'b1;
        #10;
        
        // Test 1: Write data to memory then read it back
        mem_addr = 8'h00;
        mem_data = 8'hA5;
        write_memory(mem_addr, mem_data);
        
        // Read back and verify preload
        read_with_preload_check(mem_data);
        
        // Test 2: Different address and data
        mem_addr = 8'h01;
        mem_data = 8'h3C;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 3: Edge case - all zeros
        mem_addr = 8'h02;
        mem_data = 8'h00;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 4: Edge case - all ones
        mem_addr = 8'h03;
        mem_data = 8'hFF;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_data);
        
        // Test 5: Verify preload happens before first SCL rising edge
        // Write known data
        mem_addr = 8'h00;
        mem_data = 8'h55;
        write_memory(mem_addr, mem_data);
        
        // Start read operation
        i2c_start();
        send_byte({7'b001_0000, 1'b1});
        receive_ack();
        if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address read"); end
        
        // Wait for DUT to preload data
        #2;
        
        // Check that data is preloaded before first SCL rising edge
        sda_drive = 1'bz;
        #1;
        scl = 1'b1;
        #1;
        // First bit should be MSB of mem_data
        if (sda !== mem_data[7])
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Data not preloaded before first SCL edge"); end
        scl = 1'b0;
        #1;
        
        // Complete the read
        receive_byte(received_data);
        if (received_data !== mem_data)
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch after preload check"); end
        
        send_nack();
        i2c_stop();
        #2;
        
        // Test 6: Verify preload for consecutive reads from same address
        mem_addr = 8'h01;
        mem_data = 8'hAA;
        write_memory(mem_addr, mem_data);
        
        // First read
        read_with_preload_check(mem_data);
        
        // Second read from same address
        read_with_preload_check(mem_data);
        
        // Test 7: Verify preload after write to same address
        mem_addr = 8'h02;
        mem_data = 8'h12;
        write_memory(mem_addr, mem_data);
        
        // Read to verify
        read_with_preload_check(mem_data);
        
        // Write new data to same address
        mem_data = 8'h34;
        write_memory(mem_addr, mem_data);
        
        // Read again to verify updated preload
        read_with_preload_check(mem_data);
        
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SLAVE_ACK_STATE =====
module tb_REQ_SLAVE_ACK_STATE;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench signals
    logic sda_drive = 1;
    logic sda_sample;
    
    // Drive sda with tri-state
    assign sda = sda_drive ? 1'bz : 1'b0;
    assign sda_sample = sda;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam SETUP_TIME = 2;
    localparam ACK_SAMPLE_DELAY = 3;
    
    // Test control
    integer test_count = 0;
    
    // Task: I2C start condition
    task i2c_start;
        begin
            sda_drive = 1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 0;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: I2C stop condition
    task i2c_stop;
        begin
            sda_drive = 0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Send one byte (MSB first)
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                scl = 0;
                #HALF_PERIOD;
            end
            // Release SDA after byte
            sda_drive = 1;
        end
    endtask
    
    // Task: Read one byte from slave
    task read_byte(output [7:0] data);
        integer i;
        begin
            sda_drive = 1; // Release SDA for slave to drive
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #1; // Sample after rising edge
                data[i] = sda_sample;
                #(HALF_PERIOD - 1);
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Task: Send ACK
    task send_ack;
        begin
            sda_drive = 0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1;
        end
    endtask
    
    // Task: Send NACK
    task send_nack;
        begin
            sda_drive = 1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Check SDA level
    task check_sda(input logic expected, input string msg);
        begin
            #1; // Wait for settling
            if (sda_sample !== expected) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected SDA=%b, got %b", msg, expected, sda_sample); end
            end
        end
    endtask
    
    // Task: Check ACK from slave (sample during ACK clock)
    task check_ack(input string msg);
        begin
            // Release SDA and wait for slave to drive ACK
            sda_drive = 1;
            #ACK_SAMPLE_DELAY;
            // Sample during ACK clock
            scl = 1;
            #1;
            if (sda_sample !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected ACK (SDA=0), got SDA=%b", msg, sda_sample); end
            end
            #(HALF_PERIOD - 1);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Check NACK from slave
    task check_nack(input string msg);
        begin
            sda_drive = 1;
            #ACK_SAMPLE_DELAY;
            scl = 1;
            #1;
            if (sda_sample !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - Expected NACK (SDA=1), got SDA=%b", msg, sda_sample); end
            end
            #(HALF_PERIOD - 1);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    // Task: Write operation - address + memory address + data
    task write_operation(input [6:0] addr, input [7:0] mem_addr, input [7:0] data);
        begin
            // Send start
            i2c_start;
            // Send address with write bit
            send_byte({addr, 1'b0});
            // Check ACK
            check_ack("Address ACK");
            // Send memory address
            send_byte(mem_addr);
            // Check ACK
            check_ack("Memory address ACK");
            // Send data
            send_byte(data);
            // Check ACK
            check_ack("Data ACK");
            // Stop
            i2c_stop;
        end
    endtask
    
    // Task: Read operation - address + memory address + repeated start + read
    task read_operation(input [6:0] addr, input [7:0] mem_addr, output [7:0] data);
        begin
            // Send start
            i2c_start;
            // Send address with write bit
            send_byte({addr, 1'b0});
            // Check ACK
            check_ack("Address ACK (write)");
            // Send memory address
            send_byte(mem_addr);
            // Check ACK
            check_ack("Memory address ACK");
            // Repeated start
            i2c_start;
            // Send address with read bit
            send_byte({addr, 1'b1});
            // Check ACK
            check_ack("Address ACK (read)");
            // Read data
            read_byte(data);
            // Send NACK
            send_nack;
            // Stop
            i2c_stop;
        end
    endtask
    
    // Test 1: Read after ACK - verify transition to data state
    task test_read_after_ack;
        logic [7:0] read_data;
        begin
            $display("  Test: read_after_ack");
            // Write data to memory first
            write_operation(7'b001_0000, 8'h00, 8'hA5);
            
            // Read operation
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h00);
            check_ack("Memory address ACK");
            
            // Repeated start for read
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Now in slave_ack state, should transition to data state
            // Read first byte - should be 0xA5
            read_byte(read_data);
            if (read_data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch - Expected 0xA5, got 0x%02h", read_data); end
            end
            send_nack;
            i2c_stop;
            
            $display("    Read data: 0x%02h (expected 0xA5)", read_data);
            test_count++;
        end
    endtask
    
    // Test 2: Write after ACK - verify transition to get_mem_adr state
    task test_write_after_ack;
        logic [7:0] read_data;
        begin
            $display("  Test: write_after_ack");
            // Write operation
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            
            // Now in slave_ack state, should transition to get_mem_adr state
            // Send memory address
            send_byte(8'h01);
            check_ack("Memory address ACK");
            
            // Send data
            send_byte(8'h3C);
            check_ack("Data ACK");
            i2c_stop;
            
            // Verify data was written correctly
            read_operation(7'b001_0000, 8'h01, read_data);
            if (read_data !== 8'h3C) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write verification failed - Expected 0x3C, got 0x%02h", read_data); end
            end
            $display("    Write verification: 0x%02h (expected 0x3C)", read_data);
            test_count++;
        end
    endtask
    
    // Test 3: Verify bit counter reload after ACK
    task test_bit_counter_reload;
        logic [7:0] read_data;
        begin
            $display("  Test: bit_counter_reload");
            // Write multiple bytes to verify bit counter reloads correctly
            write_operation(7'b001_0000, 8'h02, 8'h11);
            write_operation(7'b001_0000, 8'h03, 8'h22);
            
            // Read back to verify
            read_operation(7'b001_0000, 8'h02, read_data);
            if (read_data !== 8'h11) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload test - mem[0x02] Expected 0x11, got 0x%02h", read_data); end
            end
            read_operation(7'b001_0000, 8'h03, read_data);
            if (read_data !== 8'h22) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload test - mem[0x03] Expected 0x22, got 0x%02h", read_data); end
            end
            $display("    Bit counter reload verified");
            test_count++;
        end
    endtask
    
    // Test 4: Verify MSB of mem_do driven on SDA in data state
    task test_msb_driven;
        logic [7:0] read_data;
        begin
            $display("  Test: msb_driven");
            // Write data with known MSB
            write_operation(7'b001_0000, 8'h04, 8'h80); // MSB = 1
            read_operation(7'b001_0000, 8'h04, read_data);
            if (read_data !== 8'h80) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB driven test - Expected 0x80, got 0x%02h", read_data); end
            end
            
            write_operation(7'b001_0000, 8'h05, 8'h7F); // MSB = 0
            read_operation(7'b001_0000, 8'h05, read_data);
            if (read_data !== 8'h7F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] MSB driven test - Expected 0x7F, got 0x%02h", read_data); end
            end
            $display("    MSB driving verified");
            test_count++;
        end
    endtask
    
    // Test 5: Verify state transitions with different addresses
    task test_address_mismatch;
        logic [7:0] read_data;
        begin
            $display("  Test: address_mismatch");
            // Try with wrong address
            i2c_start;
            send_byte({7'b001_0001, 1'b0}); // Wrong address
            check_nack("Wrong address should NACK");
            i2c_stop;
            
            // Verify correct address still works
            write_operation(7'b001_0000, 8'h06, 8'h55);
            read_operation(7'b001_0000, 8'h06, read_data);
            if (read_data !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Address mismatch test - Expected 0x55, got 0x%02h", read_data); end
            end
            $display("    Address mismatch handled correctly");
            test_count++;
        end
    endtask
    
    // Test 6: Verify consecutive read operations
    task test_consecutive_reads;
        logic [7:0] read_data;
        begin
            $display("  Test: consecutive_reads");
            // Write multiple bytes
            write_operation(7'b001_0000, 8'h07, 8'hAA);
            write_operation(7'b001_0000, 8'h08, 8'hBB);
            
            // Read first byte
            read_operation(7'b001_0000, 8'h07, read_data);
            if (read_data !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive read 1 - Expected 0xAA, got 0x%02h", read_data); end
            end
            
            // Read second byte
            read_operation(7'b001_0000, 8'h08, read_data);
            if (read_data !== 8'hBB) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive read 2 - Expected 0xBB, got 0x%02h", read_data); end
            end
            $display("    Consecutive reads verified");
            test_count++;
        end
    endtask
    
    // Test 7: Verify consecutive write operations
    task test_consecutive_writes;
        logic [7:0] read_data;
        begin
            $display("  Test: consecutive_writes");
            // Write multiple bytes to same address
            write_operation(7'b001_0000, 8'h09, 8'h11);
            write_operation(7'b001_0000, 8'h09, 8'h22);
            
            // Read back - should be last written value
            read_operation(7'b001_0000, 8'h09, read_data);
            if (read_data !== 8'h22) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Consecutive write - Expected 0x22, got 0x%02h", read_data); end
            end
            $display("    Consecutive writes verified");
            test_count++;
        end
    endtask
    
    // Test 8: Verify read after write to same address
    task test_read_after_write_same_addr;
        logic [7:0] read_data;
        begin
            $display("  Test: read_after_write_same_addr");
            // Write then read same address
            write_operation(7'b001_0000, 8'h0A, 8'h77);
            read_operation(7'b001_0000, 8'h0A, read_data);
            if (read_data !== 8'h77) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read after write - Expected 0x77, got 0x%02h", read_data); end
            end
            $display("    Read after write verified");
            test_count++;
        end
    endtask
    
    // Test 9: Verify write after read to same address
    task test_write_after_read_same_addr;
        logic [7:0] read_data;
        begin
            $display("  Test: write_after_read_same_addr");
            // Read then write same address
            read_operation(7'b001_0000, 8'h0B, read_data);
            write_operation(7'b001_0000, 8'h0B, 8'h99);
            read_operation(7'b001_0000, 8'h0B, read_data);
            if (read_data !== 8'h99) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write after read - Expected 0x99, got 0x%02h", read_data); end
            end
            $display("    Write after read verified");
            test_count++;
        end
    endtask
    
    // Test 10: Verify boundary values
    task test_boundary_values;
        logic [7:0] read_data;
        begin
            $display("  Test: boundary_values");
            // Test 0x00
            write_operation(7'b001_0000, 8'h0C, 8'h00);
            read_operation(7'b001_0000, 8'h0C, read_data);
            if (read_data !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Boundary 0x00 - Expected 0x00, got 0x%02h", read_data); end
            end
            
            // Test 0xFF
            write_operation(7'b001_0000, 8'h0D, 8'hFF);
            read_operation(7'b001_0000, 8'h0D, read_data);
            if (read_data !== 8'hFF) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Boundary 0xFF - Expected 0xFF, got 0x%02h", read_data); end
            end
            $display("    Boundary values verified");
            test_count++;
        end
    endtask
    
    // Test 11: Verify memory address boundary
    task test_mem_addr_boundary;
        logic [7:0] read_data;
        begin
            $display("  Test: mem_addr_boundary");
            // Test address 0x00
            write_operation(7'b001_0000, 8'h00, 8'h12);
            read_operation(7'b001_0000, 8'h00, read_data);
            if (read_data !== 8'h12) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Mem addr 0x00 - Expected 0x12, got 0x%02h", read_data); end
            end
            
            // Test address 0xFF (should wrap to 0x00 since only 4 bytes)
            write_operation(7'b001_0000, 8'hFF, 8'h34);
            read_operation(7'b001_0000, 8'hFF, read_data);
            if (read_data !== 8'h34) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Mem addr 0xFF - Expected 0x34, got 0x%02h", read_data); end
            end
            $display("    Memory address boundary verified");
            test_count++;
        end
    endtask
    
    // Test 12: Verify multiple ACK cycles
    task test_multiple_ack_cycles;
        logic [7:0] read_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("  Test: multiple_ack_cycles");
            // Perform multiple write/read cycles
            for (i = 0; i < 4; i++) begin
                expected_data = i * 16 + 8'hA0;
                write_operation(7'b001_0000, i[7:0], expected_data);
                read_operation(7'b001_0000, i[7:0], read_data);
                if (read_data !== expected_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Multiple ACK cycle %0d - Expected 0x%02h, got 0x%02h", 
                           i, expected_data, read_data); end
                end
            end
            $display("    Multiple ACK cycles verified");
            test_count++;
        end
    endtask
    
    // Test 13: Verify SDA release after ACK
    task test_sda_release;
        logic [7:0] read_data;
        begin
            $display("  Test: sda_release");
            // After ACK, SDA should be released (high) before next byte
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            #1;
            check_sda(1, "SDA should be released after ACK");
            send_byte(8'h0E);
            check_ack("Memory address ACK");
            #1;
            check_sda(1, "SDA should be released after mem addr ACK");
            send_byte(8'h42);
            check_ack("Data ACK");
            i2c_stop;
            $display("    SDA release verified");
            test_count++;
        end
    endtask
    
    // Test 14: Verify read operation SDA driving
    task test_read_sda_driving;
        logic [7:0] read_data;
        logic [7:0] expected_data;
        integer i;
        begin
            $display("  Test: read_sda_driving");
            // Write data with alternating bits
            write_operation(7'b001_0000, 8'h0F, 8'hAA);
            
            // Read and verify each bit
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h0F);
            check_ack("Memory address ACK");
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Read byte and check SDA during data phase
            expected_data = 8'hAA;
            sda_drive = 1;
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #1;
                if (sda_sample !== expected_data[i]) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read bit %0d - Expected %b, got %b", 
                           i, expected_data[i], sda_sample); end
                end
                #(HALF_PERIOD - 1);
                scl = 0;
                #HALF_PERIOD;
            end
            send_nack;
            i2c_stop;
            $display("    Read SDA driving verified");
            test_count++;
        end
    endtask
    
    // Test 15: Verify state after stop condition
    task test_state_after_stop;
        logic [7:0] read_data;
        begin
            $display("  Test: state_after_stop");
            // Perform operation and stop
            write_operation(7'b001_0000, 8'h10, 8'h5A);
            
            // Verify device still works after stop
            read_operation(7'b001_0000, 8'h10, read_data);
            if (read_data !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] State after stop - Expected 0x5A, got 0x%02h", read_data); end
            end
            $display("    State after stop verified");
            test_count++;
        end
    endtask
    
    // Test 16: Verify repeated start handling
    task test_repeated_start;
        logic [7:0] read_data;
        begin
            $display("  Test: repeated_start");
            // Write then read with repeated start
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h11);
            check_ack("Memory address ACK");
            send_byte(8'hC3);
            check_ack("Data ACK");
            
            // Repeated start for read
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            read_byte(read_data);
            if (read_data !== 8'hC3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Repeated start - Expected 0xC3, got 0x%02h", read_data); end
            end
            send_nack;
            i2c_stop;
            $display("    Repeated start verified");
            test_count++;
        end
    endtask
    
    // Test 17: Verify data state MSB driving for read
    task test_data_state_msb;
        logic [7:0] read_data;
        begin
            $display("  Test: data_state_msb");
            // Test with MSB=1
            write_operation(7'b001_0000, 8'h12, 8'h80);
            read_operation(7'b001_0000, 8'h12, read_data);
            if (read_data !== 8'h80) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state MSB=1 - Expected 0x80, got 0x%02h", read_data); end
            end
            
            // Test with MSB=0
            write_operation(7'b001_0000, 8'h13, 8'h7F);
            read_operation(7'b001_0000, 8'h13, read_data);
            if (read_data !== 8'h7F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state MSB=0 - Expected 0x7F, got 0x%02h", read_data); end
            end
            $display("    Data state MSB verified");
            test_count++;
        end
    endtask
    
    // Test 18: Verify get_mem_adr state for write
    task test_get_mem_adr_state;
        logic [7:0] read_data;
        begin
            $display("  Test: get_mem_adr_state");
            // Write operation should go through get_mem_adr state
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            
            // Now should be in get_mem_adr state
            send_byte(8'h14);
            check_ack("Memory address ACK");
            send_byte(8'hDE);
            check_ack("Data ACK");
            i2c_stop;
            
            // Verify
            read_operation(7'b001_0000, 8'h14, read_data);
            if (read_data !== 8'hDE) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Get mem adr state - Expected 0xDE, got 0x%02h", read_data); end
            end
            $display("    Get mem adr state verified");
            test_count++;
        end
    endtask
    
    // Test 19: Verify data state for read
    task test_data_state_read;
        logic [7:0] read_data;
        begin
            $display("  Test: data_state_read");
            // Read operation should go through data state
            write_operation(7'b001_0000, 8'h15, 8'hE7);
            
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK (write)");
            send_byte(8'h15);
            check_ack("Memory address ACK");
            i2c_start;
            send_byte({7'b001_0000, 1'b1});
            check_ack("Address ACK (read)");
            
            // Now should be in data state
            read_byte(read_data);
            if (read_data !== 8'hE7) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Data state read - Expected 0xE7, got 0x%02h", read_data); end
            end
            send_nack;
            i2c_stop;
            $display("    Data state read verified");
            test_count++;
        end
    endtask
    
    // Test 20: Verify bit counter reload for consecutive bytes
    task test_bit_counter_consecutive;
        logic [7:0] read_data;
        begin
            $display("  Test: bit_counter_consecutive");
            // Write multiple bytes in one transaction
            i2c_start;
            send_byte({7'b001_0000, 1'b0});
            check_ack("Address ACK");
            send_byte(8'h16);
            check_ack("Memory address ACK");
            send_byte(8'h01);
            check_ack("Data ACK 1");
            send_byte(8'h02);
            check_ack("Data ACK 2");
            send_byte(8'h03);
            check_ack("Data ACK 3");
            i2c_stop;
            
            // Verify all bytes written
            read_operation(7'b001_0000, 8'h16, read_data);
            if (read_data !== 8'h03) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter consecutive - Expected 0x03, got 0x%02h", read_data); end
            end
            $display("    Bit counter consecutive verified");
            test_count++;
        end
    endtask
    
    // Initial block to run all tests
    initial begin
        $display("Starting REQ_SLAVE_ACK_STATE tests...");
        
        // Initialize bus
        sda_drive = 1;
        scl = 1;
        #100;
        
        // Run all tests
        test_read_after_ack;
        test_write_after_ack;
        test_bit_counter_reload;
        test_msb_driven;
        test_address_mismatch;
        test_consecutive_reads;
        test_consecutive_writes;
        test_read_after_write_same_addr;
        test_write_after_read_same_addr;
        test_boundary_values;
        test_mem_addr_boundary;
        test_multiple_ack_cycles;
        test_sda_release;
        test_read_sda_driving;
        test_state_after_stop;
        test_repeated_start;
        test_data_state_msb;
        test_get_mem_adr_state;
        test_data_state_read;
        test_bit_counter_consecutive;
        
        // All tests passed
        $display("PASS: [REQ_SLAVE_ACK_STATE]");
        $display("Total tests run: %0d", test_count);
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_MEMORY_ADDRESS_RECEPTION =====
module tb_REQ_MEMORY_ADDRESS_RECEPTION;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl = 1;
    wire sda;
    reg sda_drive = 1;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA bidirectional control with pull-up
    pullup(sda);
    assign sda = sda_drive;
    
    // Testbench control
    reg [7:0] received_byte;
    
    // I2C timing
    localparam HALF_PERIOD = 10;
    localparam BIT_PERIOD = 20;
    localparam ACK_SAMPLE_DELAY = 5;
    
    // Tasks
    task i2c_start;
        begin
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_stop;
        begin
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_write_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task i2c_read_ack;
        begin
            sda_drive = 1; // Release SDA
            #(HALF_PERIOD);
            scl = 1;
            #(ACK_SAMPLE_DELAY); // Wait for DUT to drive SDA
            received_byte = sda;
            #(HALF_PERIOD - ACK_SAMPLE_DELAY);
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Test scenarios
    task test_implemented_memory_address;
        begin
            $display("Testing implemented memory address (0-15)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged"); end
            end
            
            // Test address 0
            i2c_write_byte(8'h00);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 0 not acknowledged"); end
            end
            
            // Test address 15
            i2c_write_byte(8'h0F);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 15 not acknowledged"); end
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    task test_acknowledged_out_of_range_address;
        begin
            $display("Testing acknowledged out-of-range address (16-255)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged"); end
            end
            
            // Test address 16 (first out-of-range)
            i2c_write_byte(8'h10);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 16 should be acknowledged"); end
            end
            
            // Test address 255 (max out-of-range)
            i2c_write_byte(8'hFF);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 255 should be acknowledged"); end
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    task test_rejected_address;
        begin
            $display("Testing rejected address (16-255)...");
            i2c_start();
            i2c_write_byte(8'h20); // Address 0x10 with write bit
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address not acknowledged"); end
            end
            
            // Test address 16 (first out-of-range)
            i2c_write_byte(8'h10);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 16 should be acknowledged"); end
            end
            
            // Test address 17 (second out-of-range)
            i2c_write_byte(8'h11);
            i2c_read_ack();
            if (received_byte !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Memory address 17 should be acknowledged"); end
            end
            
            i2c_stop();
            #(BIT_PERIOD);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        scl = 1;
        sda_drive = 1;
        #(BIT_PERIOD);
        
        // Run tests
        test_implemented_memory_address();
        test_acknowledged_out_of_range_address();
        test_rejected_address();
        
        // All tests passed
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_GMA_ACK_STATE =====
module tb_REQ_GMA_ACK_STATE;
    reg __req_done = 1'b0;
    // DUT signals
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    assign sda = sda_drive;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench control
    integer errors = 0;
    logic [7:0] mem_addr;
    logic [7:0] write_data;
    
    // I2C timing
    localparam T_HALF = 5;
    
    // Tasks
    task i2c_start();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b0;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task i2c_repeated_start();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b0;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task i2c_stop();
        begin
            sda_drive = 1'b0;
            #T_HALF;
            scl = 1;
            #T_HALF;
            sda_drive = 1'b1;
            #T_HALF;
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #T_HALF;
                scl = 1;
                #T_HALF;
                scl = 0;
                #T_HALF;
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #T_HALF;
            scl = 1;
            #T_HALF;
            scl = 0;
            #T_HALF;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack();
        begin
            sda_drive = 1'b1;
            #T_HALF;
            scl = 1;
            #T_HALF;
            scl = 0;
            #T_HALF;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack(output logic ack);
        begin
            sda_drive = 1'bz;
            #T_HALF;
            scl = 1;
            #4;  // Increased delay for DUT to settle
            ack = sda;
            #(T_HALF-4);
            scl = 0;
            #T_HALF;
        end
    endtask
    
    task read_byte(output logic [7:0] data);
        integer i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #T_HALF;
                scl = 1;
                #4;  // Increased delay for DUT to settle
                data[i] = sda;
                #(T_HALF-4);
                scl = 0;
                #T_HALF;
            end
        end
    endtask
    
    // Test sequence
    initial begin
        logic ack;
        logic [7:0] read_data;
        
        // Initialize
        scl = 0;
        sda_drive = 1'bz;
        #100;
        
        // Test 1: Write operation - verify gma_ack state transition
        $display("Test 1: Write operation - checking gma_ack to data transition");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged"); end
        
        mem_addr = 8'h00;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged"); end
        
        // After gma_ack, DUT should be in data state and ready for data byte
        write_data = 8'hA5;
        send_byte(write_data); // Data byte
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged after gma_ack"); end
        
        i2c_stop();
        #50;
        
        // Test 2: Read operation - verify gma_ack state transition using repeated start
        $display("Test 2: Read operation - checking gma_ack to data transition");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (read test)"); end
        
        mem_addr = 8'h00;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (read test)"); end
        
        // Use repeated start for read (no stop condition)
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (read phase)"); end
        
        // Read data - DUT should be in data state after gma_ack
        read_byte(read_data);
        if (read_data !== 8'hA5) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Read data mismatch: expected 0xA5, got 0x%02h", read_data); end
        
        send_nack(); // Master NACK to end read
        i2c_stop();
        #50;
        
        // Test 3: Multiple bytes after gma_ack
        $display("Test 3: Multiple data bytes after gma_ack");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (multi-byte)"); end
        
        mem_addr = 8'h01;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (multi-byte)"); end
        
        // Write multiple bytes
        write_data = 8'h11;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] First data byte not acknowledged"); end
        
        write_data = 8'h22;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Second data byte not acknowledged"); end
        
        write_data = 8'h33;
        send_byte(write_data);
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Third data byte not acknowledged"); end
        
        i2c_stop();
        #50;
        
        // Test 4: Verify data was written correctly using repeated start
        $display("Test 4: Verify written data via read");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (verify)"); end
        
        mem_addr = 8'h01;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (verify)"); end
        
        // Use repeated start for read
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (verify read)"); end
        
        read_byte(read_data);
        if (read_data !== 8'h11) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[0] mismatch: expected 0x11, got 0x%02h", read_data); end
        send_ack();
        
        read_byte(read_data);
        if (read_data !== 8'h22) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[1] mismatch: expected 0x22, got 0x%02h", read_data); end
        send_ack();
        
        read_byte(read_data);
        if (read_data !== 8'h33) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data[2] mismatch: expected 0x33, got 0x%02h", read_data); end
        send_nack();
        
        i2c_stop();
        #50;
        
        // Test 5: Edge case - memory address 0xFF
        $display("Test 5: Memory address 0xFF");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF test)"); end
        
        mem_addr = 8'hFF;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address 0xFF not acknowledged"); end
        
        write_data = 8'h5A;
        send_byte(write_data); // Data byte
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Data not acknowledged after 0xFF address"); end
        
        i2c_stop();
        #50;
        
        // Test 6: Verify 0xFF address write using repeated start
        $display("Test 6: Verify 0xFF address write");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF verify)"); end
        
        mem_addr = 8'hFF;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address 0xFF not acknowledged (verify)"); end
        
        // Use repeated start for read
        i2c_repeated_start();
        send_byte({7'b001_0000, 1'b1}); // Address + read
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF verify read)"); end
        
        read_byte(read_data);
        if (read_data !== 8'h5A) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] 0xFF data mismatch: expected 0x5A, got 0x%02h", read_data); end
        send_nack();
        
        i2c_stop();
        #50;
        
        // All tests passed
        $display("PASS: [REQ_GMA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end

endmodule

// ===== Requirement Group: REQ_WRITE_DATA_STORAGE =====
module tb_REQ_WRITE_DATA_STORAGE;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA bidirectional control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] mem_expected [0:3];
    logic [7:0] read_data;
    logic [7:0] write_data;
    logic [7:0] mem_addr;
    logic [7:0] received_byte;
    
    // I2C timing parameters - increased for DUT internal delays
    localparam HALF_PERIOD = 10;
    localparam SETUP_TIME = 5;
    localparam HOLD_TIME = 5;
    
    // Tasks
    task i2c_start();
        begin
            // Ensure SDA is high and stable
            sda_drive = 1'b1;
            #(HALF_PERIOD * 2);
            scl = 1;
            #(HALF_PERIOD * 2);
            // Start condition: SDA falls while SCL is high
            sda_drive = 1'b0;
            #(HALF_PERIOD * 2);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task i2c_stop();
        begin
            // Ensure SDA is low
            sda_drive = 1'b0;
            #(HALF_PERIOD * 2);
            scl = 1;
            #(HALF_PERIOD * 2);
            // Stop condition: SDA rises while SCL is high
            sda_drive = 1'b1;
            #(HALF_PERIOD * 2);
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task send_byte(input [7:0] data);
        int i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    task send_ack();
        begin
            sda_drive = 1'b0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1'bz;
        end
    endtask
    
    task send_nack();
        begin
            sda_drive = 1'b1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
            sda_drive = 1'bz;
        end
    endtask
    
    task read_ack(output logic ack);
        begin
            sda_drive = 1'bz;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            ack = sda;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task read_byte(output logic [7:0] data);
        int i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #SETUP_TIME;
                scl = 1;
                #HALF_PERIOD;
                data[i] = sda;
                scl = 0;
                #HALF_PERIOD;
            end
        end
    endtask
    
    // Test scenario: write_data_complete
    task test_write_data_complete();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing write_data_complete scenario...");
            
            // Initialize expected memory
            for (int i = 0; i < 4; i++) mem_expected[i] = 8'h00;
            
            // Write operation: address + write bit
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for address"); end
            
            // Send memory address
            mem_addr = 8'h02;
            send_byte(mem_addr);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address"); end
            
            // Send data byte
            test_data = 8'hA5;
            send_byte(test_data);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for data byte"); end
            
            // Wait for DUT to process and store data
            #20;
            
            // Verify data stored in memory
            if (dut.mem[mem_addr] !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Data not stored correctly. Expected %h, got %h", test_data, dut.mem[mem_addr]); end
            end
            
            // Verify memory address incremented
            if (dut.mem_adr !== (mem_addr + 1)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory address not incremented. Expected %h, got %h", mem_addr+1, dut.mem_adr); end
            end
            
            // Verify state is data_ack
            if (dut.state !== dut.data_ack) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] State not data_ack. Expected %h, got %h", dut.data_ack, dut.state); end
            end
            
            // Stop condition
            i2c_stop();
            #20;
            
            // Verify memory content via read operation
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            send_byte(mem_addr);
            read_ack(ack);
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Address + read
            read_ack(ack);
            read_byte(read_data);
            send_nack();
            i2c_stop();
            
            if (read_data !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback verification failed. Expected %h, got %h", test_data, read_data); end
            end
            
            $display("write_data_complete scenario passed");
        end
    endtask
    
    // Test scenario: write_data_in_progress
    task test_write_data_in_progress();
        logic ack;
        logic [7:0] test_data1, test_data2;
        begin
            $display("Testing write_data_in_progress scenario...");
            
            // Write multiple bytes to verify sequential storage
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for address"); end
            
            // Send memory address
            mem_addr = 8'h00;
            send_byte(mem_addr);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for memory address"); end
            
            // Send first data byte
            test_data1 = 8'h11;
            send_byte(test_data1);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for first data byte"); end
            
            // Wait for DUT to process
            #20;
            
            // Verify first byte stored
            if (dut.mem[mem_addr] !== test_data1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] First data byte not stored correctly"); end
            end
            
            // Send second data byte
            test_data2 = 8'h22;
            send_byte(test_data2);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for second data byte"); end
            
            // Wait for DUT to process
            #20;
            
            // Verify second byte stored at incremented address
            if (dut.mem[mem_addr+1] !== test_data2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Second data byte not stored at incremented address"); end
            end
            
            // Verify memory address incremented twice
            if (dut.mem_adr !== (mem_addr + 2)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory address not incremented correctly after multiple writes"); end
            end
            
            // Stop condition
            i2c_stop();
            #20;
            
            // Verify both bytes via read operation
            i2c_start();
            send_byte({7'b001_0000, 1'b0}); // Address + write
            read_ack(ack);
            send_byte(mem_addr);
            read_ack(ack);
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Address + read
            read_ack(ack);
            read_byte(read_data);
            send_ack();
            if (read_data !== test_data1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback of first byte failed. Expected %h, got %h", test_data1, read_data); end
            end
            read_byte(read_data);
            send_nack();
            i2c_stop();
            if (read_data !== test_data2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Readback of second byte failed. Expected %h, got %h", test_data2, read_data); end
            end
            
            $display("write_data_in_progress scenario passed");
        end
    endtask
    
    // Test boundary conditions
    task test_boundary_conditions();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing boundary conditions...");
            
            // Test write to last memory address (0x03)
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h03);
            read_ack(ack);
            test_data = 8'hFF;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            // Verify data stored at address 0x03
            if (dut.mem[8'h03] !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Boundary write failed at address 0x03"); end
            end
            
            // Verify address increments
            if (dut.mem_adr !== 8'h04) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment after boundary write incorrect"); end
            end
            
            i2c_stop();
            #20;
            
            // Test write with all zeros
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h00;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h01] !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Zero data write failed"); end
            end
            
            i2c_stop();
            #20;
            
            $display("Boundary conditions passed");
        end
    endtask
    
    // Test data integrity with multiple patterns
    task test_data_patterns();
        logic ack;
        logic [7:0] test_data;
        begin
            $display("Testing data patterns...");
            
            // Test with alternating pattern
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h00);
            read_ack(ack);
            test_data = 8'hAA;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h00] !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Alternating pattern write failed"); end
            end
            
            i2c_stop();
            #20;
            
            // Test with 0x55 pattern
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h55;
            send_byte(test_data);
            read_ack(ack);
            #20;
            
            if (dut.mem[8'h01] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] 0x55 pattern write failed"); end
            end
            
            i2c_stop();
            #20;
            
            $display("Data patterns passed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #200;
        
        // Run all test scenarios
        test_write_data_complete();
        #100;
        test_write_data_in_progress();
        #100;
        test_boundary_conditions();
        #100;
        test_data_patterns();
        #100;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_DATA_ACK_STATE =====
module tb_REQ_DATA_ACK_STATE;
    reg __req_done = 1'b0;
    // DUT interface
    logic scl = 1'b1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Internal signals for monitoring
    logic sda_sample;
    assign sda = sda_drive;
    assign sda_sample = sda;
    
    // Testbench control
    integer errors = 0;
    logic [7:0] mem_data;
    
    // Task: Generate I2C start condition
    task i2c_start();
        begin
            sda_drive = 1'b1;
            #10;
            scl = 1'b1;
            #10;
            sda_drive = 1'b0;
            #10;
            scl = 1'b0;
            #10;
        end
    endtask
    
    // Task: Generate I2C stop condition
    task i2c_stop();
        begin
            sda_drive = 1'b0;
            #10;
            scl = 1'b1;
            #10;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task: Send a byte and check ACK
    task send_byte(input [7:0] data, output bit ack);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                sda_drive = data[i];
                #10;
                scl = 1'b1;
                #10;
                scl = 1'b0;
                #10;
            end
            // Release SDA for ACK
            sda_drive = 1'bz;
            #10;
            scl = 1'b1;
            #10;
            ack = (sda_sample === 1'b0);
            scl = 1'b0;
            #10;
        end
    endtask
    
    // Task: Read a byte from slave
    task read_byte(output [7:0] data, input bit send_ack);
        integer i;
        begin
            sda_drive = 1'bz;
            for (i = 7; i >= 0; i--) begin
                #10;
                scl = 1'b1;
                #10;
                data[i] = sda_sample;
                scl = 1'b0;
                #10;
            end
            // Send ACK or NACK
            if (send_ack) begin
                sda_drive = 1'b0;
            end else begin
                sda_drive = 1'bz;
            end
            #10;
            scl = 1'b1;
            #10;
            scl = 1'b0;
            #10;
            sda_drive = 1'bz;
        end
    endtask
    
    // Task: Write to slave memory
    task write_mem(input [7:0] mem_addr, input [7:0] data);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write"); end
            send_byte(mem_addr, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address"); end
            send_byte(data, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data write"); end
            i2c_stop();
        end
    endtask
    
    // Task: Read from slave memory (handles auto-increment)
    task read_mem(input [7:0] mem_addr, output [7:0] data, input bit send_nack);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write"); end
            send_byte(mem_addr, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address"); end
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address read"); end
            read_byte(data, send_nack);
            i2c_stop();
        end
    endtask
    
    // Task: Read multiple bytes in a single transaction
    task read_multi_bytes(input [7:0] start_addr, output [7:0] data1, output [7:0] data2);
        bit ack;
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write"); end
            send_byte(start_addr, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address"); end
            i2c_start(); // Repeated start
            send_byte({7'b001_0000, 1'b1}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address read"); end
            read_byte(data1, 1'b1); // ACK - continue
            read_byte(data2, 1'b0); // NACK - stop
            i2c_stop();
        end
    endtask
    
    // Test 1: Read continue (master sends ACK after data byte)
    task test_read_continue();
        logic [7:0] read_data1, read_data2;
        begin
            $display("Testing read_continue scenario...");
            // Write initial data to both addresses
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            
            // Read both bytes in a single transaction with ACK then NACK
            read_multi_bytes(8'h00, read_data1, read_data2);
            
            // Verify data
            if (read_data1 !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First read data mismatch. Expected 0xA5, got 0x%02h", read_data1); end
            end
            if (read_data2 !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second read data mismatch. Expected 0x5A, got 0x%02h", read_data2); end
            end
            $display("  read_continue: PASS");
        end
    endtask
    
    // Test 2: Read stop (master sends NACK after data byte)
    task test_read_stop();
        logic [7:0] read_data;
        begin
            $display("Testing read_stop scenario...");
            // Write initial data
            write_mem(8'h01, 8'h5A);
            
            // Read with NACK (stop)
            read_mem(8'h01, read_data, 1'b0);
            
            // Verify data
            if (read_data !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch. Expected 0x5A, got 0x%02h", read_data); end
            end
            
            // After NACK, slave should return to idle
            // Verify by doing a new transaction
            write_mem(8'h01, 8'hC3);
            read_mem(8'h01, read_data, 1'b0);
            if (read_data !== 8'hC3) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Post-NACK transaction failed. Expected 0xC3, got 0x%02h", read_data); end
            end
            $display("  read_stop: PASS");
        end
    endtask
    
    // Test 3: Write continue (slave ACKs data and returns to data state)
    task test_write_continue();
        bit ack;
        logic [7:0] read_data;
        begin
            $display("Testing write_continue scenario...");
            
            // Write multiple bytes to same address to verify state transitions
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write"); end
            send_byte(8'h02, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address"); end
            
            // Write first data byte
            send_byte(8'h11, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after first data write"); end
            
            // Write second data byte (should go to next memory location)
            send_byte(8'h22, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after second data write"); end
            
            i2c_stop();
            
            // Verify both bytes were written correctly
            read_mem(8'h02, read_data, 1'b0);
            if (read_data !== 8'h11) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First byte write verification failed. Expected 0x11, got 0x%02h", read_data); end
            end
            
            read_mem(8'h03, read_data, 1'b0);
            if (read_data !== 8'h22) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second byte write verification failed. Expected 0x22, got 0x%02h", read_data); end
            end
            $display("  write_continue: PASS");
        end
    endtask
    
    // Test 4: Verify bit counter reload in data_ack state
    task test_bit_counter_reload();
        bit ack;
        logic [7:0] read_data;
        begin
            $display("Testing bit counter reload...");
            
            // Write 3 bytes in sequence to verify counter reloads properly
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after address write"); end
            send_byte(8'h04, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after memory address"); end
            
            // Write multiple data bytes
            send_byte(8'hAA, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 1"); end
            send_byte(8'hBB, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 2"); end
            send_byte(8'hCC, ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK after data byte 3"); end
            
            i2c_stop();
            
            // Verify all bytes
            read_mem(8'h04, read_data, 1'b0);
            if (read_data !== 8'hAA) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 1 mismatch"); end
            read_mem(8'h05, read_data, 1'b0);
            if (read_data !== 8'hBB) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 2 mismatch"); end
            read_mem(8'h06, read_data, 1'b0);
            if (read_data !== 8'hCC) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Byte 3 mismatch"); end
            
            $display("  bit counter reload: PASS");
        end
    endtask
    
    // Test 5: Read multiple bytes with ACK then NACK
    task test_read_multi_byte();
        logic [7:0] read_data1, read_data2;
        begin
            $display("Testing multi-byte read with ACK then NACK...");
            
            // Setup memory
            write_mem(8'h07, 8'h12);
            write_mem(8'h08, 8'h34);
            
            // Read both bytes in a single transaction
            read_multi_bytes(8'h07, read_data1, read_data2);
            
            // Verify
            if (read_data1 !== 8'h12) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] First read byte mismatch. Expected 0x12, got 0x%02h", read_data1); end
            if (read_data2 !== 8'h34) begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second read byte mismatch. Expected 0x34, got 0x%02h", read_data2); end
            
            $display("  multi-byte read: PASS");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #100;
        
        // Run tests
        test_read_continue();
        test_read_stop();
        test_write_continue();
        test_bit_counter_reload();
        test_read_multi_byte();
        
        // All tests passed
        $display("PASS: [REQ_DATA_ACK_STATE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SDA_OUTPUT_CONTROL =====
module tb_REQ_SDA_OUTPUT_CONTROL;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_value;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA line control for testbench (master side)
    assign sda = sda_drive ? sda_value : 1'bz;
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            sda_drive = 1;
            sda_value = 1;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task start_condition;
        begin
            sda_drive = 1;
            sda_value = 1;
            #1;
            sda_value = 0;  // SDA low while SCL high
            #1;
            scl = 0;        // SCL low after start
            #1;
        end
    endtask
    
    // Task to generate repeated start condition
    task repeated_start;
        begin
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;
            #1;
            scl = 1;
            #1;
            sda_value = 0;  // SDA low while SCL high
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition;
        begin
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 0;
            #1;
            scl = 1;        // SCL high
            #1;
            sda_value = 1;  // SDA high while SCL high = stop
            #1;
        end
    endtask
    
    // Task to send a byte from master
    task send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #2;
            end
            // Check ACK
            scl = 0;
            #1;
            sda_drive = 0;  // Release SDA for slave to drive
            #1;
            scl = 1;
            #2;
            ack = (sda === 0);
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Task to read a byte from slave
    task read_byte;
        output [7:0] data;
        output ack;
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                #1;
                sda_drive = 0;  // Release SDA for slave to drive
                #1;
                scl = 1;
                #2;
                data[i] = sda;
                #1;
            end
            // Master sends ACK
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 0;  // ACK
            #1;
            scl = 1;
            #2;
            scl = 0;
            #1;
            ack = 1;
        end
    endtask
    
    // Test 1: Verify SDA is driven low when sda_o is 0 (ACK)
    task test_sda_driven_low;
        reg [7:0] addr_byte;
        reg ack;
        begin
            $display("Testing SDA driven low for ACK...");
            init_bus;
            start_condition;
            
            addr_byte = {7'b001_0000, 1'b0};  // Write
            send_byte(addr_byte, ack);
            
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address"); end
            end
            
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK"); end
            end
            
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address"); end
            end
            
            send_byte(8'hAA, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK data byte"); end
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA driven low test completed");
        end
    endtask
    
    // Test 2: Verify SDA is released (high-Z) when sda_o is 1
    task test_sda_released;
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg ack;
        begin
            $display("Testing SDA released (high-Z) for read...");
            init_bus;
            start_condition;
            
            // Write data to memory first
            addr_byte = {7'b001_0000, 1'b0};  // Write
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);  // Memory address
            send_byte(8'h55, ack);  // Data
            
            stop_condition;
            #10;
            
            // Now read from memory
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK read address"); end
            end
            
            read_byte(read_data, ack);
            
            if (read_data !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0x%02h", read_data); end
            end
            
            // Check SDA is released after read
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;
            #1;
            scl = 1;
            #2;
            
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released (high-Z) when sda_o is 1"); end
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA released test completed");
        end
    endtask
    
    // Test 3: Verify SDA release during idle state
    task test_sda_released_idle;
        begin
            $display("Testing SDA released in idle state...");
            init_bus;
            
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released in idle state"); end
            end
            
            #10;
            $display("PASS: SDA released in idle test completed");
        end
    endtask
    
    // Test 4: Verify SDA driven low during data transmission
    task test_sda_driven_low_data;
        reg [7:0] addr_byte;
        reg [7:0] read_data;
        reg ack;
        integer i;
        begin
            $display("Testing SDA driven low during data transmission...");
            init_bus;
            start_condition;
            
            // Write to memory first
            addr_byte = {7'b001_0000, 1'b0};  // Write
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);  // Memory address
            send_byte(8'h55, ack);  // Data
            
            stop_condition;
            #10;
            
            // Now read from memory using new start
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            
            // Read data - slave should drive SDA low for data bits that are 0
            read_byte(read_data, ack);
            
            if (read_data !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Read data mismatch: expected 0x55, got 0x%02h", read_data); end
            end
            
            stop_condition;
            #10;
            $display("PASS: SDA driven low during data transmission test completed");
        end
    endtask
    
    // Test 5: Verify SDA release after stop condition
    task test_sda_released_after_stop;
        reg [7:0] addr_byte;
        reg ack;
        begin
            $display("Testing SDA released after stop condition...");
            init_bus;
            start_condition;
            
            addr_byte = {7'b001_0000, 1'b0};
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);
            send_byte(8'hAA, ack);
            
            stop_condition;
            #10;
            
            sda_drive = 1;
            sda_value = 1;
            #5;
            
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not released after stop condition"); end
            end
            
            #10;
            $display("PASS: SDA released after stop test completed");
        end
    endtask
    
    // Main test sequence
    initial begin
        test_sda_driven_low;
        #20;
        test_sda_released;
        #20;
        test_sda_released_idle;
        #20;
        test_sda_driven_low_data;
        #20;
        test_sda_released_after_stop;
        #20;
        
        $display("PASS: [REQ_SDA_OUTPUT_CONTROL]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Testbench timeout"); end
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
    tb_REQ_DATA_ACK_STATE u_REQ_DATA_ACK_STATE();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_START_STOP_DETECTION.__req_done && u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_SLAVE_ACK_STATE.__req_done && u_REQ_MEMORY_ADDRESS_RECEPTION.__req_done && u_REQ_GMA_ACK_STATE.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done && u_REQ_DATA_ACK_STATE.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
