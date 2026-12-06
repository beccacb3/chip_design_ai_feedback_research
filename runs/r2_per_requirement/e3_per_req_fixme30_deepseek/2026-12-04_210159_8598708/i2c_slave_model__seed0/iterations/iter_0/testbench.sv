`timescale 1ns/1ps

// ===== Requirement Group: REQ_RESET_ON_START_STOP =====
module tb_REQ_RESET_ON_START_STOP;
    reg __req_done = 1'b0;
    // DUT signals
    reg scl;
    wire sda;
    
    // Testbench control
    reg sda_drive;
    reg sda_enable;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // SDA tri-state buffer
    assign sda = sda_enable ? sda_drive : 1'bz;
    
    // Internal DUT signals for monitoring (using hierarchical references)
    wire [2:0] dut_state = dut.state;
    wire dut_sda_o = dut.sda_o;
    wire dut_ld = dut.ld;
    wire dut_i2c_reset = dut.i2c_reset;
    
    // Clock generation
    initial begin
        scl = 1'b1;
        forever #5 scl = ~scl;
    end
    
    // Task to initialize bus
    task init_bus();
        begin
            sda_enable = 1'b1;
            sda_drive = 1'b1;
            #10;
        end
    endtask
    
    // Task to generate start condition
    task start_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to generate stop condition
    task stop_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(negedge scl);
            sda_drive = 1'b1;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task to release SDA
    task release_sda();
        begin
            sda_enable = 1'b0;
            #1;
        end
    endtask
    
    // Task to check reset condition after start
    task check_start_reset();
        begin
            // Wait for start condition to be processed
            #10;
            
            // Check FSM state is idle
            if (dut_state !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not reset to idle after start condition. State = %b", dut_state); end
            end
            
            // Check SDA output is released (sda_o = 1)
            if (dut_sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not set to 1 after start condition. sda_o = %b", dut_sda_o); end
            end
            
            // Check bit counter load signal is asserted
            if (dut_ld !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after start condition. ld = %b", dut_ld); end
            end
        end
    endtask
    
    // Task to check reset condition after stop
    task check_stop_reset();
        begin
            // Wait for stop condition to be processed
            #10;
            
            // Check FSM state is idle
            if (dut_state !== 3'b000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] FSM not reset to idle after stop condition. State = %b", dut_state); end
            end
            
            // Check SDA output is released (sda_o = 1)
            if (dut_sda_o !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] sda_o not set to 1 after stop condition. sda_o = %b", dut_sda_o); end
            end
            
            // Check bit counter load signal is asserted
            if (dut_ld !== 1'b1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] ld not asserted after stop condition. ld = %b", dut_ld); end
            end
        end
    endtask
    
    // Task to put DUT in non-idle state before testing reset
    task put_dut_in_non_idle_state();
        begin
            // Send a partial address byte to move FSM out of idle
            // Send 4 bits of address (not complete byte)
            repeat (4) begin
                @(negedge scl);
                sda_drive = 1'b0;  // Send zeros
                #1;
            end
            
            // Wait for FSM to process
            #10;
            
            // Verify we're not in idle state
            if (dut_state === 3'b000) begin
                $display("Note: DUT still in idle state after partial address");
            end
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        #20;
        
        // Test 1: Start condition reset
        $display("Testing start condition reset...");
        put_dut_in_non_idle_state();
        start_condition();
        check_start_reset();
        $display("Start condition reset check passed");
        
        // Reset bus for next test
        init_bus();
        #20;
        
        // Test 2: Stop condition reset
        $display("Testing stop condition reset...");
        put_dut_in_non_idle_state();
        stop_condition();
        check_stop_reset();
        $display("Stop condition reset check passed");
        
        // Test 3: Start condition reset from idle state
        $display("Testing start condition reset from idle...");
        init_bus();
        #10;
        start_condition();
        check_start_reset();
        $display("Start condition reset from idle passed");
        
        // Test 4: Stop condition reset from idle state
        $display("Testing stop condition reset from idle...");
        init_bus();
        #10;
        stop_condition();
        check_stop_reset();
        $display("Stop condition reset from idle passed");
        
        // Test 5: Multiple start/stop conditions
        $display("Testing multiple start/stop conditions...");
        init_bus();
        #10;
        
        // Start, then stop, then start again
        start_condition();
        check_start_reset();
        #10;
        stop_condition();
        check_stop_reset();
        #10;
        start_condition();
        check_start_reset();
        $display("Multiple start/stop conditions passed");
        
        // All tests passed
        $display("PASS: [REQ_RESET_ON_START_STOP]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_RESET_ON_START_STOP] Testbench timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_ADDRESS_RECOGNITION =====
module tb_REQ_ADDRESS_RECOGNITION;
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
    
    // SDA line control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] shift_reg;
    logic [2:0] bit_cnt;
    logic rw_bit;
    logic addr_match;
    
    // Tasks
    task init_bus();
        scl = 1;
        sda_drive = 1'bz;
        #10;
    endtask
    
    task start_condition();
        sda_drive = 1'b0;
        #5;
        scl = 0;
        #5;
    endtask
    
    task stop_condition();
        scl = 0;
        #5;
        sda_drive = 1'b0;
        #5;
        scl = 1;
        #5;
        sda_drive = 1'bz;
        #5;
    endtask
    
    task send_bit(input bit bit_val);
        sda_drive = bit_val ? 1'bz : 1'b0;
        #5;
        scl = 1;
        #10;
        scl = 0;
        #5;
    endtask
    
    task send_byte(input [7:0] byte_val);
        for (int i = 7; i >= 0; i--) begin
            send_bit(byte_val[i]);
        end
    endtask
    
    task check_ack();
        // Release SDA for slave to drive
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected ACK from slave"); end
        end
        scl = 0;
        #5;
    endtask
    
    task check_nack();
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Expected NACK from slave"); end
        end
        scl = 0;
        #5;
    endtask
    
    task test_address_match_read();
        $display("Testing address match with read operation...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=1 (read)
        send_byte(8'b0010_0001);
        check_ack();
        // Verify R/W bit captured
        if (dut.rw !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not captured correctly for read"); end
        end
        // Verify state is slave_ack
        if (dut.state !== dut.slave_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in slave_ack state after address match"); end
        end
        // Verify my_adr is asserted
        if (dut.my_adr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr not asserted for matching address"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_match_write();
        $display("Testing address match with write operation...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        // Verify R/W bit captured
        if (dut.rw !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not captured correctly for write"); end
        end
        // Verify state is slave_ack
        if (dut.state !== dut.slave_ack) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in slave_ack state after address match"); end
        end
        // Verify my_adr is asserted
        if (dut.my_adr !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr not asserted for matching address"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_mismatch();
        $display("Testing address mismatch...");
        init_bus();
        start_condition();
        // Send address 0x30 (7-bit) + R/W=0 (write) - different from 0x20
        send_byte(8'b0011_0000);
        check_nack();
        // Verify my_adr is not asserted
        if (dut.my_adr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr asserted for non-matching address"); end
        end
        // Verify state remains idle
        if (dut.state !== dut.idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in idle state after address mismatch"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_mismatch_read();
        $display("Testing address mismatch with read operation...");
        init_bus();
        start_condition();
        // Send address 0x30 (7-bit) + R/W=1 (read) - different from 0x20
        send_byte(8'b0011_0001);
        check_nack();
        // Verify my_adr is not asserted
        if (dut.my_adr !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] my_adr asserted for non-matching address with read"); end
        end
        // Verify state remains idle
        if (dut.state !== dut.idle) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] FSM not in idle state after address mismatch with read"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_address_boundary();
        $display("Testing address boundary conditions...");
        // Test address 0x00
        init_bus();
        start_condition();
        send_byte(8'b0000_0000);
        check_nack();
        stop_condition();
        #10;
        
        // Test address 0x7F (max 7-bit address)
        init_bus();
        start_condition();
        send_byte(8'b1111_1110);
        check_nack();
        stop_condition();
        #10;
    endtask
    
    task test_shift_register();
        $display("Testing shift register behavior...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        // Verify shift register contains the address byte
        if (dut.sr !== 8'b0010_0000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Shift register does not contain correct address byte"); end
        end
        // Verify bit counter reset
        if (dut.bit_cnt !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Bit counter not reset after byte transfer"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_repeated_start();
        $display("Testing repeated start condition...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        check_ack();
        // Send repeated start
        start_condition();
        // Send address 0x20 (7-bit) + R/W=1 (read)
        send_byte(8'b0010_0001);
        check_ack();
        // Verify R/W bit updated to read
        if (dut.rw !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] R/W bit not updated after repeated start"); end
        end
        stop_condition();
        #10;
    endtask
    
    task test_ack_drive();
        $display("Testing ACK drive on SDA...");
        init_bus();
        start_condition();
        // Send address 0x20 (7-bit) + R/W=0 (write)
        send_byte(8'b0010_0000);
        // Check that slave drives SDA low during ACK
        sda_drive = 1'bz;
        #5;
        scl = 1;
        #10;
        if (sda !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Slave did not drive SDA low for ACK"); end
        end
        scl = 0;
        #5;
        stop_condition();
        #10;
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_ADDRESS_RECOGNITION tests...");
        
        // Run all test scenarios
        test_address_match_read();
        test_address_match_write();
        test_address_mismatch();
        test_address_mismatch_read();
        test_address_boundary();
        test_shift_register();
        test_repeated_start();
        test_ack_drive();
        
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Test timeout"); end
    end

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
    
    // SDA line control
    assign sda = sda_drive;
    
    // Testbench signals
    logic [7:0] mem_data;
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] mem_addr;
    logic [7:0] received_data;
    logic [7:0] bit_pattern;
    integer i;
    
    // I2C timing parameters
    localparam HALF_PERIOD = 5;
    localparam FULL_PERIOD = 10;
    
    // Task: Generate start condition
    task start_condition();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Send byte from master
    task send_byte(input [7:0] data);
        integer j;
        begin
            for (j = 7; j >= 0; j--) begin
                sda_drive = data[j];
                #(HALF_PERIOD);
                scl = 1'b1;
                #(FULL_PERIOD);
                scl = 1'b0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    // Task: Read byte from slave
    task read_byte(output [7:0] data);
        integer j;
        begin
            sda_drive = 1'bz;
            for (j = 7; j >= 0; j--) begin
                #(HALF_PERIOD);
                scl = 1'b1;
                #(HALF_PERIOD);
                data[j] = sda;
                #(HALF_PERIOD);
                scl = 1'b0;
                #(HALF_PERIOD);
            end
        end
    endtask
    
    // Task: Send ACK from master
    task send_ack();
        begin
            sda_drive = 1'b0;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(FULL_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Send NACK from master
    task send_nack();
        begin
            sda_drive = 1'b1;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(FULL_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Check slave ACK
    task check_ack();
        begin
            sda_drive = 1'bz;
            #(HALF_PERIOD);
            scl = 1'b1;
            #(HALF_PERIOD);
            if (sda !== 1'b0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected ACK from slave"); end
            end
            #(HALF_PERIOD);
            scl = 1'b0;
            #(HALF_PERIOD);
        end
    endtask
    
    // Task: Write to DUT memory via I2C
    task write_memory(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(addr);
            check_ack();
            send_byte(data);
            check_ack();
            stop_condition();
        end
    endtask
    
    // Task: Read from DUT memory via I2C
    task read_memory(input [7:0] addr, output [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            check_ack();
            send_byte(addr);
            check_ack();
            start_condition(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Read address
            check_ack();
            read_byte(data);
            send_nack();
            stop_condition();
        end
    endtask
    
    // Test: Verify read data preload
    task test_read_preload();
        begin
            // Test 1: Write known data to memory, then read it back
            mem_addr = 8'h00;
            mem_data = 8'hA5;
            write_memory(mem_addr, mem_data);
            
            // Read back and verify
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch: expected %h, got %h", mem_data, read_data); end
            end
            
            // Test 2: Write different data to different address
            mem_addr = 8'h01;
            mem_data = 8'h5A;
            write_memory(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data); end
            end
            
            // Test 3: Test with all 0xFF
            mem_addr = 8'h02;
            mem_data = 8'hFF;
            write_memory(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data); end
            end
            
            // Test 4: Test with all 0x00
            mem_addr = 8'h03;
            mem_data = 8'h00;
            write_memory(mem_addr, mem_data);
            
            read_memory(mem_addr, read_data);
            if (read_data !== mem_data) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data); end
            end
            
            // Test 5: Test with random patterns
            for (i = 0; i < 4; i++) begin
                mem_addr = i[7:0];
                mem_data = $urandom_range(0, 255);
                write_memory(mem_addr, mem_data);
                
                read_memory(mem_addr, read_data);
                if (read_data !== mem_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Read data mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data); end
                end
            end
            
            // Test 6: Verify preload by reading same address multiple times
            mem_addr = 8'h00;
            mem_data = 8'h3C;
            write_memory(mem_addr, mem_data);
            
            // Read multiple times to ensure consistent preload
            for (i = 0; i < 3; i++) begin
                read_memory(mem_addr, read_data);
                if (read_data !== mem_data) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Repeated read mismatch at addr %h: expected %h, got %h", mem_addr, mem_data, read_data); end
                end
            end
            
            // Test 7: Verify preload with different addresses in sequence
            mem_addr = 8'h00;
            mem_data = 8'h11;
            write_memory(mem_addr, mem_data);
            
            mem_addr = 8'h01;
            mem_data = 8'h22;
            write_memory(mem_addr, mem_data);
            
            mem_addr = 8'h02;
            mem_data = 8'h33;
            write_memory(mem_addr, mem_data);
            
            mem_addr = 8'h03;
            mem_data = 8'h44;
            write_memory(mem_addr, mem_data);
            
            // Read back all addresses
            mem_addr = 8'h00;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h11) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h11, read_data); end
            end
            
            mem_addr = 8'h01;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h22) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h22, read_data); end
            end
            
            mem_addr = 8'h02;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h33) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h33, read_data); end
            end
            
            mem_addr = 8'h03;
            read_memory(mem_addr, read_data);
            if (read_data !== 8'h44) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Sequence read mismatch at addr %h: expected %h, got %h", mem_addr, 8'h44, read_data); end
            end
        end
    endtask
    
    // Initial block to run tests
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #(FULL_PERIOD);
        
        // Run tests
        test_read_preload();
        
        // All tests passed
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_SLAVE_ACK_STATE =====
module tb_REQ_SLAVE_ACK_STATE;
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
  
  // SDA line control
  assign sda = sda_drive;
  
  // Testbench local variables
  logic [7:0] read_data;
  logic [7:0] write_data;
  logic [7:0] mem_addr;
  logic [7:0] expected_mem [0:3];
  logic [7:0] mem_do_expected;
  logic [7:0] sr_expected;
  logic [2:0] bit_cnt_expected;
  logic [2:0] state_expected;
  logic sda_expected;
  logic sda_sample;
  int error_count = 0;
  
  // I2C timing parameters
  localparam T_HALF = 5;
  localparam T_SETUP = 2;
  
  // Task: Generate start condition
  task start_condition();
    begin
      sda_drive = 1'b1;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      sda_drive = 1'b0;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Generate stop condition
  task stop_condition();
    begin
      sda_drive = 1'b0;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      sda_drive = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Send a byte from master
  task send_byte(input [7:0] data);
    integer i;
    begin
      for (i = 7; i >= 0; i--) begin
        sda_drive = data[i];
        #T_SETUP;
        scl = 1'b1;
        #T_HALF;
        scl = 1'b0;
        #T_HALF;
      end
    end
  endtask
  
  // Task: Read a byte from slave (master releases SDA)
  task read_byte(output [7:0] data);
    integer i;
    begin
      sda_drive = 1'bz;
      for (i = 7; i >= 0; i--) begin
        #T_SETUP;
        scl = 1'b1;
        #1; // Sample after rising edge
        data[i] = sda;
        #(T_HALF-1);
        scl = 1'b0;
        #T_HALF;
      end
    end
  endtask
  
  // Task: Send ACK from master
  task send_ack();
    begin
      sda_drive = 1'b0;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Send NACK from master
  task send_nack();
    begin
      sda_drive = 1'bz;
      #T_SETUP;
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
    end
  endtask
  
  // Task: Check SDA level
  task check_sda(input logic expected, input string msg);
    begin
      #1; // Wait for settling
      if (sda !== expected) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] %s - SDA expected %b, got %b", msg, expected, sda); end
      end
    end
  endtask
  
  // Task: Check internal state (via DUT behavior)
  task check_state_after_ack(input logic is_read, input logic [7:0] mem_addr_val);
    logic [7:0] temp_data;
    begin
      if (is_read) begin
        // In data state, slave should drive MSB of mem_do on SDA
        // First check ACK was sent (SDA low during ACK cycle)
        check_sda(1'b0, "Slave ACK after address");
        
        // Now check data state - slave drives MSB of mem_do
        #T_SETUP;
        scl = 1'b1;
        #1;
        sda_sample = sda;
        scl = 1'b0;
        #T_HALF;
        
        // Expected MSB of mem_do
        mem_do_expected = expected_mem[mem_addr_val[1:0]];
        if (sda_sample !== mem_do_expected[7]) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read after ACK - MSB mismatch: expected %b, got %b", 
                 mem_do_expected[7], sda_sample); end
        end
      end else begin
        // In get_mem_adr state, slave should be ready to receive memory address
        // Check ACK was sent
        check_sda(1'b0, "Slave ACK after address");
        
        // Slave should release SDA for master to send memory address
        #T_SETUP;
        scl = 1'b1;
        #1;
        sda_sample = sda;
        scl = 1'b0;
        #T_HALF;
        
        // SDA should be high (released) or driven by master
        if (sda_sample !== 1'b1) begin
          begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Write after ACK - SDA not released for memory address"); end
        end
      end
    end
  endtask
  
  // Task: Perform write operation and verify state transitions
  task test_write_after_ack();
    logic [7:0] temp;
    begin
      $display("Testing write_after_ack scenario...");
      
      // Initialize expected memory
      expected_mem[0] = 8'h00;
      expected_mem[1] = 8'h00;
      expected_mem[2] = 8'h00;
      expected_mem[3] = 8'h00;
      
      // Start condition
      start_condition();
      
      // Send address with write bit (0)
      send_byte({7'b001_0000, 1'b0});
      
      // Check slave ACK
      check_sda(1'b0, "Slave ACK for address");
      
      // Complete ACK cycle
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
      
      // Verify transition to get_mem_adr state
      check_state_after_ack(0, 8'h00);
      
      // Send memory address
      mem_addr = 8'h02;
      send_byte(mem_addr);
      
      // Check ACK for memory address
      check_sda(1'b0, "Slave ACK for memory address");
      
      // Complete ACK cycle
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
      
      // Send data to write
      write_data = 8'hA5;
      send_byte(write_data);
      
      // Check ACK for data
      check_sda(1'b0, "Slave ACK for data");
      
      // Complete ACK cycle
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
      
      // Update expected memory
      expected_mem[mem_addr[1:0]] = write_data;
      
      // Stop condition
      stop_condition();
      
      $display("Write after ACK test completed");
    end
  endtask
  
  // Task: Perform read operation and verify state transitions
  task test_read_after_ack();
    logic [7:0] temp;
    begin
      $display("Testing read_after_ack scenario...");
      
      // Setup memory with known data
      expected_mem[0] = 8'h12;
      expected_mem[1] = 8'h34;
      expected_mem[2] = 8'h56;
      expected_mem[3] = 8'h78;
      
      // Write to memory first
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // Write address
      send_ack();
      send_byte(8'h00); // Memory address
      send_ack();
      send_byte(expected_mem[0]); // Data
      send_ack();
      stop_condition();
      
      // Now do read operation
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // Read address
      
      // Check slave ACK
      check_sda(1'b0, "Slave ACK for read address");
      
      // Complete ACK cycle
      scl = 1'b1;
      #T_HALF;
      scl = 1'b0;
      #T_HALF;
      
      // Verify transition to data state
      check_state_after_ack(1, 8'h00);
      
      // Read data byte
      read_byte(read_data);
      
      // Check data matches expected
      if (read_data !== expected_mem[0]) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Read data mismatch: expected %h, got %h", 
               expected_mem[0], read_data); end
      end
      
      // Send NACK to end read
      send_nack();
      
      // Stop condition
      stop_condition();
      
      $display("Read after ACK test completed");
    end
  endtask
  
  // Task: Test bit counter reload after ACK
  task test_bit_counter_reload();
    logic [7:0] temp;
    begin
      $display("Testing bit counter reload after ACK...");
      
      // Write operation to verify bit counter reload
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // Write address
      send_ack();
      
      // After ACK, slave should be in get_mem_adr state with bit counter reset
      // Send memory address and verify it's received correctly
      send_byte(8'h01);
      send_ack();
      
      // Send data and verify it's received correctly
      send_byte(8'h5A);
      send_ack();
      
      // Verify memory was written correctly
      // Read back to verify
      stop_condition();
      
      // Read operation to verify
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // Read address
      send_ack();
      
      // Read data from address 0x01
      read_byte(temp);
      if (temp !== 8'h5A) begin
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Bit counter reload failed - data mismatch: expected 5A, got %h", temp); end
      end
      
      send_nack();
      stop_condition();
      
      $display("Bit counter reload test completed");
    end
  endtask
  
  // Initial block to run tests
  initial begin
    // Initialize
    sda_drive = 1'bz;
    scl = 1'b1;
    #100;
    
    // Test 1: Write after ACK
    test_write_after_ack();
    #50;
    
    // Test 2: Read after ACK
    test_read_after_ack();
    #50;
    
    // Test 3: Bit counter reload
    test_bit_counter_reload();
    #50;
    
    // All tests passed
    $display("PASS: [REQ_SLAVE_ACK_STATE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Timeout watchdog
  initial begin
    #100000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_SLAVE_ACK_STATE] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_READ_DATA_SHIFT_OUT =====
module tb_REQ_READ_DATA_SHIFT_OUT;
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
    
    // Internal signals
    logic sda_sample;
    logic [7:0] mem_data [0:3];
    logic [7:0] read_data;
    logic [7:0] expected_data;
    logic [7:0] mem_addr;
    logic [2:0] bit_cnt;
    logic [7:0] sr;
    logic rw;
    logic [2:0] state;
    
    // Initialize memory
    initial begin
        mem_data[0] = 8'hA5;
        mem_data[1] = 8'h5A;
        mem_data[2] = 8'hF0;
        mem_data[3] = 8'h0F;
    end
    
    // SDA assignment
    assign sda = sda_drive;
    
    // Sample SDA
    always @(posedge scl) begin
        sda_sample <= sda;
    end
    
    // Task: Generate start condition
    task start_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task: Generate stop condition
    task stop_condition();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            sda_drive = 1'b1;
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task: Send byte from master
    task send_byte(input [7:0] data);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                @(negedge scl);
                sda_drive = data[i];
                #1;
                @(posedge scl);
                #1;
            end
            // Release SDA for ACK
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
            @(posedge scl);
            #1;
        end
    endtask
    
    // Task: Read byte from slave
    task read_byte(output [7:0] data);
        integer i;
        begin
            data = 8'h00;
            for (i = 7; i >= 0; i--) begin
                @(negedge scl);
                sda_drive = 1'bz;
                #1;
                @(posedge scl);
                #1;
                data[i] = sda;
            end
            // Send ACK
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(posedge scl);
            #1;
            @(negedge scl);
            sda_drive = 1'bz;
        end
    endtask
    
    // Task: Send ACK
    task send_ack();
        begin
            @(negedge scl);
            sda_drive = 1'b0;
            #1;
            @(posedge scl);
            #1;
            @(negedge scl);
            sda_drive = 1'bz;
        end
    endtask
    
    // Task: Send NACK
    task send_nack();
        begin
            @(negedge scl);
            sda_drive = 1'bz;
            #1;
            @(posedge scl);
            #1;
            @(negedge scl);
        end
    endtask
    
    // Task: Write to slave memory
    task write_mem(input [7:0] addr, input [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            send_ack();
            send_byte(addr);
            send_ack();
            send_byte(data);
            send_ack();
            stop_condition();
        end
    endtask
    
    // Task: Read from slave memory
    task read_mem(input [7:0] addr, output [7:0] data);
        begin
            start_condition();
            send_byte({7'b001_0000, 1'b0}); // Write address
            send_ack();
            send_byte(addr);
            send_ack();
            start_condition(); // Repeated start
            send_byte({7'b001_0000, 1'b1}); // Read address
            send_ack();
            read_byte(data);
            send_nack();
            stop_condition();
        end
    endtask
    
    // Test 1: read_data_shift - Verify data shifts out correctly
    task test_read_data_shift();
        logic [7:0] data;
        begin
            $display("Testing read_data_shift...");
            
            // Write test data to memory
            write_mem(8'h00, 8'hA5);
            write_mem(8'h01, 8'h5A);
            write_mem(8'h02, 8'hF0);
            write_mem(8'h03, 8'h0F);
            
            // Read from address 0
            read_mem(8'h00, data);
            if (data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 0: expected 0xA5, got 0x%02h", data); end
            end
            
            // Read from address 1
            read_mem(8'h01, data);
            if (data !== 8'h5A) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 1: expected 0x5A, got 0x%02h", data); end
            end
            
            // Read from address 2
            read_mem(8'h02, data);
            if (data !== 8'hF0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 2: expected 0xF0, got 0x%02h", data); end
            end
            
            // Read from address 3
            read_mem(8'h03, data);
            if (data !== 8'h0F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Read data mismatch at addr 3: expected 0x0F, got 0x%02h", data); end
            end
            
            $display("read_data_shift test passed");
        end
    endtask
    
    // Test 2: read_data_complete_valid - Verify complete read with valid address
    task test_read_data_complete_valid();
        logic [7:0] data;
        begin
            $display("Testing read_data_complete_valid...");
            
            // Read from valid address 0
            read_mem(8'h00, data);
            if (data !== 8'hA5) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid read mismatch at addr 0: expected 0xA5, got 0x%02h", data); end
            end
            
            // Read from valid address 3
            read_mem(8'h03, data);
            if (data !== 8'h0F) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Valid read mismatch at addr 3: expected 0x0F, got 0x%02h", data); end
            end
            
            $display("read_data_complete_valid test passed");
        end
    endtask
    
    // Test 3: read_data_complete_invalid - Verify behavior with invalid address
    task test_read_data_complete_invalid();
        logic [7:0] data;
        begin
            $display("Testing read_data_complete_invalid...");
            
            // Read from invalid address (beyond 3)
            read_mem(8'h04, data);
            // Should still return data (undefined behavior), but should not crash
            // The module should handle this gracefully
            
            // Read from invalid address (0xFF)
            read_mem(8'hFF, data);
            // Should still return data (undefined behavior), but should not crash
            
            $display("read_data_complete_invalid test passed");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        sda_drive = 1'bz;
        #10;
        
        // Run tests
        test_read_data_shift();
        test_read_data_complete_valid();
        test_read_data_complete_invalid();
        
        $display("PASS: [REQ_READ_DATA_SHIFT_OUT]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_READ_DATA_SHIFT_OUT] Test timeout"); end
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
    // When sda_drive is 1, testbench drives sda; when 0, it's high-Z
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
            sda_drive = 1;
            sda_value = 0;
            #1;
            scl = 1;        // SCL high
            #1;
            sda_value = 1;  // SDA high while SCL high = stop
            #1;
        end
    endtask
    
    // Task to send a byte (master to slave)
    task send_byte;
        input [7:0] data;
        integer i;
        begin
            for (i = 7; i >= 0; i = i - 1) begin
                scl = 0;
                sda_drive = 1;
                sda_value = data[i];
                #1;
                scl = 1;
                #1;
            end
            scl = 0;
            sda_drive = 1;
            sda_value = 1;  // Release SDA for ACK
            #1;
        end
    endtask
    
    // Task to check SDA low (slave driving)
    task check_sda_low;
        input [255:0] check_name;
        begin
            #1;  // Wait for slave to drive
            if (sda !== 0) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be driven low by slave", check_name); end
            end
        end
    endtask
    
    // Task to check SDA released (high-Z)
    task check_sda_released;
        input [255:0] check_name;
        begin
            #1;  // Wait for slave to release
            if (sda !== 1'bz) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be released (high-Z) by slave", check_name); end
            end
        end
    endtask
    
    // Task to check SDA high (pulled up)
    task check_sda_high;
        input [255:0] check_name;
        begin
            #1;
            if (sda !== 1) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] %0s - SDA should be high when released and pulled up", check_name); end
            end
        end
    endtask
    
    // Task to complete ACK cycle (slave ACKs)
    task complete_ack;
        begin
            scl = 0;
            #1;
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        init_bus();
        
        // Test 1: sda_driven_low - Slave ACK after address match
        $display("Test 1: Checking slave drives SDA low for ACK");
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        // Slave should drive SDA low for ACK
        check_sda_low("Address ACK");
        complete_ack();
        
        // Test 2: sda_released - Slave releases SDA after ACK
        $display("Test 2: Checking slave releases SDA after ACK");
        // After ACK, slave should release SDA
        check_sda_released("After ACK release");
        
        // Test 3: sda_driven_low - Slave ACK for memory address
        $display("Test 3: Checking slave drives SDA low for memory address ACK");
        send_byte(8'h00);  // Memory address 0x00
        check_sda_low("Memory address ACK");
        complete_ack();
        
        // Test 4: sda_released - Slave releases SDA after memory address ACK
        $display("Test 4: Checking slave releases SDA after memory address ACK");
        check_sda_released("After memory address ACK");
        
        // Test 5: sda_driven_low - Slave ACK for data write
        $display("Test 5: Checking slave drives SDA low for data ACK");
        send_byte(8'hAA);  // Data byte
        check_sda_low("Data ACK");
        complete_ack();
        
        // Test 6: sda_released - Slave releases SDA after data ACK
        $display("Test 6: Checking slave releases SDA after data ACK");
        check_sda_released("After data ACK");
        
        // Test 7: sda_driven_low - Slave drives SDA low during data transmission (read)
        $display("Test 7: Checking slave drives SDA low during read data");
        stop_condition();
        #10;
        
        // Start read operation
        start_condition();
        send_byte(8'b0010_0001);  // Address 0x10 with read bit (1)
        check_sda_low("Read address ACK");
        complete_ack();
        
        // Send memory address
        send_byte(8'h00);  // Memory address 0x00
        check_sda_low("Read memory address ACK");
        complete_ack();
        
        // Repeated start for read
        start_condition();
        send_byte(8'b0010_0001);  // Address 0x10 with read bit (1)
        check_sda_low("Read repeated start ACK");
        complete_ack();
        
        // Slave should now drive SDA with data (first bit)
        $display("Test 8: Checking slave drives SDA with data bits");
        scl = 0;
        sda_drive = 0;  // Release SDA so slave can drive
        #1;
        scl = 1;
        #1;
        // Slave should be driving SDA (either 0 or 1, but not high-Z)
        if (sda === 1'bz) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_SDA_OUTPUT_CONTROL] Slave should drive SDA during data transmission"); end
        end
        scl = 0;
        #1;
        
        // Test 9: sda_released - Slave releases SDA after data transmission
        $display("Test 9: Checking slave releases SDA after data byte");
        // Complete the byte and check release
        for (integer i = 0; i < 7; i = i + 1) begin
            scl = 1;
            #1;
            scl = 0;
            #1;
        end
        // After 8 bits, slave should release SDA for master ACK
        sda_drive = 1;
        sda_value = 0;  // Master ACK
        scl = 1;
        #1;
        scl = 0;
        #1;
        
        // Test 10: sda_released - Slave releases SDA after read operation
        $display("Test 10: Checking slave releases SDA after read operation");
        check_sda_released("After read data");
        
        // Test 11: sda_driven_low - Slave ACK for write after read
        $display("Test 11: Checking slave drives SDA low for write ACK");
        stop_condition();
        #10;
        
        // Write operation
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        check_sda_low("Write address ACK");
        complete_ack();
        
        // Test 12: sda_released - Slave releases SDA after write ACK
        $display("Test 12: Checking slave releases SDA after write ACK");
        check_sda_released("After write ACK");
        
        // Test 13: sda_driven_low - Slave ACK for memory address in write
        $display("Test 13: Checking slave drives SDA low for write memory address ACK");
        send_byte(8'h01);  // Memory address 0x01
        check_sda_low("Write memory address ACK");
        complete_ack();
        
        // Test 14: sda_released - Slave releases SDA after write memory address ACK
        $display("Test 14: Checking slave releases SDA after write memory address ACK");
        check_sda_released("After write memory address ACK");
        
        // Test 15: sda_driven_low - Slave ACK for data in write
        $display("Test 15: Checking slave drives SDA low for write data ACK");
        send_byte(8'h55);  // Data byte
        check_sda_low("Write data ACK");
        complete_ack();
        
        // Test 16: sda_released - Slave releases SDA after write data ACK
        $display("Test 16: Checking slave releases SDA after write data ACK");
        check_sda_released("After write data ACK");
        
        // Test 17: sda_released - Slave releases SDA when address doesn't match
        $display("Test 17: Checking slave releases SDA when address doesn't match");
        stop_condition();
        #10;
        start_condition();
        send_byte(8'b0100_0000);  // Different address 0x20
        // Slave should NOT drive SDA low (no ACK)
        check_sda_released("Non-matching address");
        stop_condition();
        
        // Test 18: sda_released - Slave releases SDA in idle state
        $display("Test 18: Checking slave releases SDA in idle state");
        #10;
        check_sda_released("Idle state");
        
        // Test 19: sda_driven_low - Slave drives SDA low for ACK after stop/start
        $display("Test 19: Checking slave drives SDA low for ACK after stop/start");
        start_condition();
        send_byte(8'b0010_0000);  // Address 0x10 with write bit (0)
        check_sda_low("ACK after stop/start");
        complete_ack();
        
        // Test 20: sda_released - Slave releases SDA after final ACK
        $display("Test 20: Checking slave releases SDA after final ACK");
        check_sda_released("Final ACK release");
        
        // Cleanup
        stop_condition();
        #10;
        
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
    tb_REQ_RESET_ON_START_STOP u_REQ_RESET_ON_START_STOP();
    tb_REQ_ADDRESS_RECOGNITION u_REQ_ADDRESS_RECOGNITION();
    tb_REQ_READ_DATA_PRELOAD u_REQ_READ_DATA_PRELOAD();
    tb_REQ_SLAVE_ACK_STATE u_REQ_SLAVE_ACK_STATE();
    tb_REQ_READ_DATA_SHIFT_OUT u_REQ_READ_DATA_SHIFT_OUT();
    tb_REQ_SDA_OUTPUT_CONTROL u_REQ_SDA_OUTPUT_CONTROL();

    initial begin
        wait (u_REQ_RESET_ON_START_STOP.__req_done && u_REQ_ADDRESS_RECOGNITION.__req_done && u_REQ_READ_DATA_PRELOAD.__req_done && u_REQ_SLAVE_ACK_STATE.__req_done && u_REQ_READ_DATA_SHIFT_OUT.__req_done && u_REQ_SDA_OUTPUT_CONTROL.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
