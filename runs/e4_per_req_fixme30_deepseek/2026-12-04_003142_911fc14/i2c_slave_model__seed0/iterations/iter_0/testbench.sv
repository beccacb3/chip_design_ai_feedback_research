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
    
    // Internal signals for monitoring
    reg sta_reg, sto_reg;
    wire i2c_reset;
    
    // Monitor DUT internal signals
    assign i2c_reset = dut.i2c_reset;
    
    // Task to initialize bus
    task init_bus;
        begin
            scl = 1;
            // Drive sda high through pull-up (use weak driver)
            force dut.sda = 1'b1;
            #10;
            release dut.sda;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task generate_start;
        begin
            // SDA high, SCL high
            force dut.sda = 1'b1;
            #5;
            // SDA falls while SCL high
            force dut.sda = 1'b0;
            #5;
            // SCL falls
            scl = 0;
            #5;
            release dut.sda;
        end
    endtask
    
    // Task to generate stop condition
    task generate_stop;
        begin
            // SDA low, SCL low
            force dut.sda = 1'b0;
            scl = 0;
            #5;
            // SCL rises
            scl = 1;
            #5;
            // SDA rises while SCL high
            force dut.sda = 1'b1;
            #5;
            release dut.sda;
        end
    endtask
    
    // Task to generate clock pulse with data
    task clock_pulse(input bit data);
        begin
            // Set data while SCL low
            force dut.sda = data;
            #5;
            // SCL rises
            scl = 1;
            #5;
            // SCL falls
            scl = 0;
            #5;
            release dut.sda;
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
    
    // Task to check no detection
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
        // Initialize
        init_bus();
        #10;
        
        // Test 1: start_detected
        $display("Test: start_detected");
        generate_start();
        check_start_detected();
        #10;
        
        // Reset state by generating stop
        generate_stop();
        #10;
        
        // Test 2: stop_detected
        $display("Test: stop_detected");
        generate_stop();
        check_stop_detected();
        #10;
        
        // Reset state by generating start
        generate_start();
        #10;
        
        // Test 3: low_clock_data_zero
        $display("Test: low_clock_data_zero");
        // Ensure SCL is low
        scl = 0;
        #5;
        // Drive SDA low while SCL low - should not trigger detection
        force dut.sda = 1'b0;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Test 4: low_clock_data_one
        $display("Test: low_clock_data_one");
        // Ensure SCL is low
        scl = 0;
        #5;
        // Drive SDA high while SCL low - should not trigger detection
        force dut.sda = 1'b1;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Additional edge case: SDA transitions while SCL low
        $display("Test: transition while SCL low");
        scl = 0;
        #5;
        // Transition SDA from high to low while SCL low
        force dut.sda = 1'b1;
        #5;
        force dut.sda = 1'b0;
        #10;
        check_no_detection();
        release dut.sda;
        #10;
        
        // Test start after stop detection
        $display("Test: start after stop");
        generate_start();
        check_start_detected();
        #10;
        
        // Test stop after start detection
        $display("Test: stop after start");
        generate_stop();
        check_stop_detected();
        #10;
        
        // Final cleanup
        init_bus();
        #10;
        
        $display("PASS: [REQ_START_STOP_DETECTION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Testbench timeout"); end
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
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] mem_addr;
    logic [7:0] received_data;
    logic [7:0] shift_reg;
    logic [2:0] bit_cnt;
    logic rw_bit;
    logic ack_received;
    logic stop_detected;
    logic start_detected;
    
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
    
    // Initialize memory through write operation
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
    
    // Read operation with data preload check
    task read_with_preload_check(input [7:0] addr, input [7:0] expected);
        begin
            i2c_start();
            send_byte({7'b001_0000, 1'b1}); // Read address
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after address read"); end
            
            send_byte(addr);
            receive_ack();
            if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after memory address"); end
            
            // Now read data - first byte should be preloaded from memory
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
        read_with_preload_check(mem_addr, mem_data);
        
        // Test 2: Different address and data
        mem_addr = 8'h01;
        mem_data = 8'h3C;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_addr, mem_data);
        
        // Test 3: Edge case - all zeros
        mem_addr = 8'h02;
        mem_data = 8'h00;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_addr, mem_data);
        
        // Test 4: Edge case - all ones
        mem_addr = 8'h03;
        mem_data = 8'hFF;
        write_memory(mem_addr, mem_data);
        read_with_preload_check(mem_addr, mem_data);
        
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
        
        send_byte(mem_addr);
        receive_ack();
        if (!ack_received) begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK after memory address"); end
        
        // Check that data is preloaded before first SCL rising edge
        // The DUT should have mem_do loaded with mem[mem_addr]
        // We can verify by checking the first bit on SDA after ACK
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
        read_with_preload_check(mem_addr, mem_data);
        
        // Second read from same address
        read_with_preload_check(mem_addr, mem_data);
        
        // Test 7: Verify preload after write to same address
        mem_addr = 8'h02;
        mem_data = 8'h12;
        write_memory(mem_addr, mem_data);
        
        // Read to verify
        read_with_preload_check(mem_addr, mem_data);
        
        // Write new data to same address
        mem_data = 8'h34;
        write_memory(mem_addr, mem_data);
        
        // Read again to verify updated preload
        read_with_preload_check(mem_addr, mem_data);
        
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Test timeout"); end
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
    
    // SDA bidirectional control
    assign sda = sda_drive;
    
    // Testbench control
    integer errors = 0;
    reg [7:0] received_byte;
    reg [7:0] mem_addr;
    reg [7:0] mem_data;
    
    // I2C timing
    localparam HALF_PERIOD = 5;
    localparam BIT_PERIOD = 10;
    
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
            #(HALF_PERIOD);
            received_byte = sda;
            scl = 0;
            #(HALF_PERIOD);
        end
    endtask
    
    task i2c_read_byte(output [7:0] data);
        integer i;
        begin
            sda_drive = 1; // Release SDA
            for (i = 7; i >= 0; i--) begin
                #(HALF_PERIOD);
                scl = 1;
                #(HALF_PERIOD);
                data[i] = sda;
                scl = 0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    task i2c_write_ack;
        begin
            sda_drive = 0;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
            scl = 0;
            #(HALF_PERIOD);
            sda_drive = 1;
        end
    endtask
    
    task i2c_write_nack;
        begin
            sda_drive = 1;
            #(HALF_PERIOD);
            scl = 1;
            #(HALF_PERIOD);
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
        #100000;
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
            #1;
            ack = sda;
            #(T_HALF-1);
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
                #1;
                data[i] = sda;
                #(T_HALF-1);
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
        
        // Test 2: Read operation - verify gma_ack state transition
        $display("Test 2: Read operation - checking gma_ack to data transition");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (read test)"); end
        
        mem_addr = 8'h00;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (read test)"); end
        
        // Restart for read
        i2c_stop();
        #10;
        i2c_start();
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
        
        // Test 4: Verify data was written correctly
        $display("Test 4: Verify written data via read");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (verify)"); end
        
        mem_addr = 8'h01;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address not acknowledged (verify)"); end
        
        i2c_stop();
        #10;
        i2c_start();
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
        
        // Test 6: Verify 0xFF address write
        $display("Test 6: Verify 0xFF address write");
        i2c_start();
        send_byte({7'b001_0000, 1'b0}); // Address + write
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Address not acknowledged (0xFF verify)"); end
        
        mem_addr = 8'hFF;
        send_byte(mem_addr); // Memory address
        read_ack(ack);
        if (ack !== 1'b0) begin if (!__req_done) $fatal(1, "FAIL: [REQ_GMA_ACK_STATE] Memory address 0xFF not acknowledged (verify)"); end
        
        i2c_stop();
        #10;
        i2c_start();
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
    int error_count = 0;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam SETUP_TIME = 2;
    
    // Tasks
    task i2c_start();
        begin
            sda_drive = 1'b1;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 1'b0;
            #HALF_PERIOD;
            scl = 0;
            #HALF_PERIOD;
        end
    endtask
    
    task i2c_stop();
        begin
            sda_drive = 1'b0;
            #SETUP_TIME;
            scl = 1;
            #HALF_PERIOD;
            sda_drive = 1'b1;
            #HALF_PERIOD;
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
            
            // Verify data stored in memory
            #10;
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
            #10;
            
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
            
            // Verify first byte stored
            #10;
            if (dut.mem[mem_addr] !== test_data1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] First data byte not stored correctly"); end
            end
            
            // Send second data byte
            test_data2 = 8'h22;
            send_byte(test_data2);
            read_ack(ack);
            if (!ack) begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] No ACK for second data byte"); end
            
            // Verify second byte stored at incremented address
            #10;
            if (dut.mem[mem_addr+1] !== test_data2) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Second data byte not stored at incremented address"); end
            end
            
            // Verify memory address incremented twice
            if (dut.mem_adr !== (mem_addr + 2)) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory address not incremented correctly after multiple writes"); end
            end
            
            // Stop condition
            i2c_stop();
            #10;
            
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
            #10;
            
            // Verify data stored at address 0x03
            if (dut.mem[8'h03] !== test_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Boundary write failed at address 0x03"); end
            end
            
            // Verify address wraps or increments (depending on implementation)
            if (dut.mem_adr !== 8'h04) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Address increment after boundary write incorrect"); end
            end
            
            i2c_stop();
            #10;
            
            // Test write with all zeros
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h00;
            send_byte(test_data);
            read_ack(ack);
            #10;
            
            if (dut.mem[8'h01] !== 8'h00) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Zero data write failed"); end
            end
            
            i2c_stop();
            #10;
            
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
            #10;
            
            if (dut.mem[8'h00] !== 8'hAA) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Alternating pattern write failed"); end
            end
            
            i2c_stop();
            #10;
            
            // Test with 0x55 pattern
            i2c_start();
            send_byte({7'b001_0000, 1'b0});
            read_ack(ack);
            send_byte(8'h01);
            read_ack(ack);
            test_data = 8'h55;
            send_byte(test_data);
            read_ack(ack);
            #10;
            
            if (dut.mem[8'h01] !== 8'h55) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] 0x55 pattern write failed"); end
            end
            
            i2c_stop();
            #10;
            
            $display("Data patterns passed");
        end
    endtask
    
    // Main test flow
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #100;
        
        // Run all test scenarios
        test_write_data_complete();
        #50;
        test_write_data_in_progress();
        #50;
        test_boundary_conditions();
        #50;
        test_data_patterns();
        #50;
        
        // All tests passed
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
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
    
    // Task: Read from slave memory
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
    
    // Test 1: Read continue (master sends ACK after data byte)
    task test_read_continue();
        logic [7:0] read_data;
        begin
            $display("Testing read_continue scenario...");
            // Write initial data
            write_mem(8'h00, 8'hA5);
            
            // Read with ACK (continue)
            read_mem(8'h00, read_data, 1'b1);
            
            // Verify data
            if (read_data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch. Expected 0xA5, got 0x%02h", read_data); end
            end
            
            // After ACK, slave should be in data state and ready for next read
            // Perform another read to verify state
            read_mem(8'h00, read_data, 1'b0);
            if (read_data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Second read data mismatch. Expected 0xA5, got 0x%02h", read_data); end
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
            
            // Read first byte with ACK (continue)
            i2c_start();
            send_byte({7'b001_0000, 1'b0}, read_data1[0]); // dummy ack
            send_byte(8'h07, read_data1[0]); // dummy ack
            i2c_start();
            send_byte({7'b001_0000, 1'b1}, read_data1[0]); // dummy ack
            read_byte(read_data1, 1'b1); // ACK - continue
            
            // Read second byte with NACK (stop)
            read_byte(read_data2, 1'b0); // NACK - stop
            i2c_stop();
            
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
    // When sda_drive is 1, testbench drives sda_value
    // When sda_drive is 0, testbench releases sda (high-Z)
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
    // Returns 1 if slave ACKs, 0 if NACK
    task send_byte;
        input [7:0] data;
        output ack;
        integer i;
        begin
            // Send 8 bits MSB first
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
    // Returns the data and ACK status
    task read_byte;
        output [7:0] data;
        output ack;
        integer i;
        begin
            data = 8'h00;
            // Read 8 bits MSB first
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
            
            // Send address with write bit (0)
            addr_byte = {7'b001_0000, 1'b0};  // 0x20
            send_byte(addr_byte, ack);
            
            // Check that SDA is low during ACK (slave drives it)
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK address"); end
            end
            
            // Verify SDA is low during ACK period
            // The slave should have driven SDA low
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] SDA not driven low during ACK"); end
            end
            
            // Send memory address
            send_byte(8'h00, ack);
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK memory address"); end
            end
            
            // Send data byte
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
            
            // Send address with read bit (1)
            addr_byte = {7'b001_0000, 1'b1};  // 0x21
            send_byte(addr_byte, ack);
            
            if (ack !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave did not ACK read address"); end
            end
            
            // Read data from slave
            read_byte(read_data, ack);
            
            // After read, slave should release SDA
            // Check that SDA is high-Z (not driven by slave)
            scl = 0;
            #1;
            sda_drive = 1;
            sda_value = 1;  // Master releases SDA
            #1;
            scl = 1;
            #2;
            
            // Slave should not drive SDA when sda_o is 1
            // SDA should be high (pulled up by master or external)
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
            
            // In idle state, slave should not drive SDA
            // SDA should be high (released)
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
            
            // Now read from memory
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);  // Memory address
            
            // Restart to read
            stop_condition;
            #5;
            start_condition;
            addr_byte = {7'b001_0000, 1'b1};  // Read
            send_byte(addr_byte, ack);
            
            // Read data - slave should drive SDA low for data bits that are 0
            read_byte(read_data, ack);
            
            // Verify data matches what we wrote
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
            
            // Send address and data
            addr_byte = {7'b001_0000, 1'b0};
            send_byte(addr_byte, ack);
            send_byte(8'h00, ack);
            send_byte(8'hAA, ack);
            
            stop_condition;
            #10;
            
            // After stop, slave should release SDA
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
        // Run all tests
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
        
        // All tests passed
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
    tb_REQ_ADDRESS_RECOGNITION u_REQ_ADDRESS_RECOGNITION();
    tb_REQ_READ_DATA_PRELOAD u_REQ_READ_DATA_PRELOAD();
    tb_REQ_MEMORY_ADDRESS_RECEPTION u_REQ_MEMORY_ADDRESS_RECEPTION();
    tb_REQ_GMA_ACK_STATE u_REQ_GMA_ACK_STATE();
    tb_REQ_WRITE_DATA_STORAGE u_REQ_WRITE_DATA_STORAGE();
    tb_REQ_DATA_ACK_STATE u_REQ_DATA_ACK_STATE();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_START_STOP_DETECTION.__req_done && u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_MEMORY_ADDRESS_RECEPTION.__req_done && u_REQ_GMA_ACK_STATE.__req_done && u_REQ_WRITE_DATA_STORAGE.__req_done && u_REQ_DATA_ACK_STATE.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
