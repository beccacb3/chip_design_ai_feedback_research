`timescale 1ns/1ps

module tb_i2c_slave_model;

// DUT interface
logic scl = 1;
wire sda;
logic sda_drive = 1'b1; // 1 = release, 0 = drive low

// DUT instantiation
i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
);

// SDA tri-state control
assign sda = sda_drive ? 1'bz : 1'b0;

// Testbench signals
logic [7:0] mem_expected [0:15];
logic [7:0] read_data;
logic [7:0] mem_addr;
logic [7:0] data_byte;
logic [7:0] received_data;
logic [7:0] shift_out_data;
logic [7:0] mem_do_expected;
logic [2:0] bit_cnt;
logic [7:0] sr;
logic rw_bit;
logic my_adr;
logic acc_done;
logic ld;
logic sda_o;
logic [2:0] state;
logic sta, sto, d_sta, d_sto;
logic i2c_reset;
logic [7:0] mem_adr;
logic [7:0] mem_do;

// DUT internal signal access (for verification)
assign sta = dut.sta;
assign sto = dut.sto;
assign d_sta = dut.d_sta;
assign d_sto = dut.d_sto;
assign i2c_reset = dut.i2c_reset;
assign sr = dut.sr;
assign rw_bit = dut.rw;
assign my_adr = dut.my_adr;
assign acc_done = dut.acc_done;
assign ld = dut.ld;
assign sda_o = dut.sda_o;
assign state = dut.state;
assign mem_adr = dut.mem_adr;
assign mem_do = dut.mem_do;

// Initialize expected memory
initial begin
    for (int i = 0; i < 16; i++) begin
        mem_expected[i] = 8'h00;
    end
end

// Task: Generate I2C start condition
task i2c_start();
    begin
        sda_drive = 1'b1;
        #10;
        scl = 1;
        #10;
        sda_drive = 1'b0;
        #10;
        scl = 0;
        #10;
    end
endtask

// Task: Generate I2C stop condition
task i2c_stop();
    begin
        sda_drive = 1'b0;
        #10;
        scl = 1;
        #10;
        sda_drive = 1'b1;
        #10;
        scl = 0;
        #10;
    end
endtask

// Task: Send a byte (MSB first) and return ACK status
task send_byte(input [7:0] byte_data, output logic ack);
    begin
        // Send 8 data bits
        for (int i = 7; i >= 0; i--) begin
            sda_drive = byte_data[i];
            #5;
            scl = 1;
            #10;
            scl = 0;
            #5;
        end
        // ACK cycle - release SDA first, then clock
        sda_drive = 1'b1;
        #10; // Ensure SDA is stable high before clock
        scl = 1;
        #10;
        ack = (sda === 1'b0);
        scl = 0;
        #5;
        sda_drive = 1'b1;
        #5;
    end
endtask

// Task: Read a byte from slave (MSB first) and send ACK/NACK
task read_byte(output [7:0] byte_data, input logic send_ack);
    begin
        byte_data = 8'h00;
        sda_drive = 1'b1;
        for (int i = 7; i >= 0; i--) begin
            #5;
            scl = 1;
            #10;
            byte_data[i] = sda;
            scl = 0;
            #5;
        end
        // ACK/NACK cycle
        sda_drive = send_ack ? 1'b0 : 1'b1;
        #5;
        scl = 1;
        #10;
        scl = 0;
        #5;
        sda_drive = 1'b1;
        #5;
    end
endtask

// Task: Check SDA output state
task check_sda(input logic expected, input string msg);
    begin
        #1;
        if (sda !== expected) begin
            $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: %s - Expected SDA=%b, got %b", msg, expected, sda);
        end
    end
endtask

// Task: Check internal state
task check_state(input [2:0] expected, input string msg);
    begin
        #1;
        if (state !== expected) begin
            $fatal(1, "FAIL: %s - Expected state=%b, got %b", msg, expected, state);
        end
    end
endtask

// Task: Check start/stop detection
task check_start_stop(input logic exp_sta, input logic exp_sto, input string msg);
    begin
        #1;
        if (sta !== exp_sta || sto !== exp_sto) begin
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: %s - Expected sta=%b sto=%b, got sta=%b sto=%b", 
                   msg, exp_sta, exp_sto, sta, sto);
        end
    end
endtask

// Task: Check reset behavior (FSM state and SDA output)
task check_reset(input string msg);
    begin
        #1;
        if (state !== 3'b000) begin
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: %s - Expected idle state, got %b", msg, state);
        end
        if (sda_o !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: %s - Expected sda_o=1, got %b", msg, sda_o);
        end
        if (ld !== 1'b1) begin
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: %s - Expected ld=1, got %b", msg, ld);
        end
    end
endtask

// Task: Reset DUT to idle state using start+stop
task reset_dut();
    begin
        i2c_start();
        #1;
        // After start: sta=1, sto=0
        check_start_stop(1'b1, 1'b0, "reset_start");
        check_reset("reset_start");
        
        i2c_stop();
        #1;
        // After stop: sta=0, sto=1
        check_start_stop(1'b0, 1'b1, "reset_stop");
        check_reset("reset_stop");
        
        // Start again to clear sto for next test
        i2c_start();
        #1;
        check_start_stop(1'b1, 1'b0, "reset_clear");
        i2c_stop();
        #1;
    end
endtask

// Test 1: Start/Stop detection
task test_start_stop_detection();
    begin
        $display("Testing start/stop detection...");
        
        // Test start condition
        i2c_start();
        check_start_stop(1'b1, 1'b0, "start_detected");
        check_reset("start_reset");
        
        // Test stop condition
        i2c_stop();
        check_start_stop(1'b0, 1'b1, "stop_detected");
        check_reset("stop_reset");
        
        // Start again to clear sto
        i2c_start();
        check_start_stop(1'b1, 1'b0, "start_after_stop");
        
        // Test SDA low while SCL low (no start/stop)
        sda_drive = 1'b0;
        scl = 0;
        #10;
        check_start_stop(1'b1, 1'b0, "low_clock_data_zero");
        
        // Test SDA high while SCL low (no start/stop)
        sda_drive = 1'b1;
        scl = 0;
        #10;
        check_start_stop(1'b1, 1'b0, "low_clock_data_one");
        
        // Reset to idle
        reset_dut();
    end
endtask

// Test 2: Address recognition - write operation
task test_address_write();
    logic ack;
    begin
        $display("Testing address recognition (write)...");
        
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack); // Address + write bit
        
        #1;
        if (!my_adr) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - Expected my_adr=1");
        end
        if (rw_bit !== 1'b0) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - Expected rw=0, got %b", rw_bit);
        end
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - Expected ACK");
        end
        check_state(3'b010, "write_after_ack"); // get_mem_adr state
        
        // Send memory address
        send_byte(8'h05, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - Expected ACK");
        end
        if (mem_adr !== 8'h05) begin
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - Expected mem_adr=5, got %h", mem_adr);
        end
        check_state(3'b100, "gma_ack_active"); // data state
        
        // Send data byte
        send_byte(8'hAA, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - Expected ACK");
        end
        if (dut.mem[5] !== 8'hAA) begin
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - Expected mem[5]=AA, got %h", dut.mem[5]);
        end
        mem_expected[5] = 8'hAA;
        
        // Stop
        i2c_stop();
        #10;
    end
endtask

// Test 3: Address recognition - read operation
task test_address_read();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing address recognition (read)...");
        
        // Preload memory
        dut.mem[3] = 8'h55;
        mem_expected[3] = 8'h55;
        
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack); // Address + read bit
        
        #1;
        if (!my_adr) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - Expected my_adr=1");
        end
        if (rw_bit !== 1'b1) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - Expected rw=1, got %b", rw_bit);
        end
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - Expected ACK");
        end
        
        // Check preload
        #1;
        if (mem_do !== 8'h55) begin
            $fatal(1, "FAIL [REQ_READ_DATA_PRELOAD]: read_preload - Expected mem_do=55, got %h", mem_do);
        end
        
        check_state(3'b100, "read_after_ack"); // data state
        
        // Read data byte
        read_byte(data, 1'b1); // Send ACK
        if (data !== 8'h55) begin
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - Expected 55, got %h", data);
        end
        
        // Stop
        i2c_stop();
        #10;
    end
endtask

// Test 4: Address mismatch
task test_address_mismatch();
    logic ack;
    begin
        $display("Testing address mismatch...");
        
        i2c_start();
        send_byte({7'b001_0001, 1'b0}, ack); // Different address
        
        #1;
        if (my_adr) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - Expected my_adr=0");
        end
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - Expected no ACK");
        end
        
        i2c_stop();
        #10;
    end
endtask

// Test 5: Out of range memory address
task test_out_of_range_address();
    logic ack;
    begin
        $display("Testing out-of-range memory address...");
        
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack); // Address + write
        
        // Send out-of-range address (16-255)
        send_byte(8'h10, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: rejected_address - Expected no ACK for out-of-range");
        end
        
        i2c_stop();
        #10;
    end
endtask

// Test 6: Read continue/stop behavior
task test_read_continue_stop();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing read continue/stop...");
        
        // Preload memory
        dut.mem[0] = 8'h11;
        dut.mem[1] = 8'h22;
        mem_expected[0] = 8'h11;
        mem_expected[1] = 8'h22;
        
        // Read with continue (ACK)
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack); // Address + read
        read_byte(data, 1'b1); // ACK to continue
        if (data !== 8'h11) begin
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - Expected 11, got %h", data);
        end
        check_state(3'b100, "read_continue"); // data state
        
        // Read next byte
        read_byte(data, 1'b0); // NACK to stop
        if (data !== 8'h22) begin
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - Expected 22, got %h", data);
        end
        check_state(3'b000, "read_stop"); // idle state
        
        i2c_stop();
        #10;
    end
endtask

// Test 7: Write continue behavior
task test_write_continue();
    logic ack;
    begin
        $display("Testing write continue...");
        
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack); // Address + write
        send_byte(8'h00, ack); // Memory address
        send_byte(8'h33, ack); // Data byte 1
        send_byte(8'h44, ack); // Data byte 2
        
        if (dut.mem[0] !== 8'h33) begin
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - Expected mem[0]=33, got %h", dut.mem[0]);
        end
        if (dut.mem[1] !== 8'h44) begin
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - Expected mem[1]=44, got %h", dut.mem[1]);
        end
        mem_expected[0] = 8'h33;
        mem_expected[1] = 8'h44;
        
        check_state(3'b100, "write_continue"); // data state
        
        i2c_stop();
        #10;
    end
endtask

// Test 8: SDA output control
task test_sda_output_control();
    logic ack;
    begin
        $display("Testing SDA output control...");
        
        // Test released state
        sda_drive = 1'b1;
        #10;
        check_sda(1'b1, "sda_released");
        
        // Test driven low (during ACK)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack); // Address + write
        #1;
        check_sda(1'b0, "sda_driven_low"); // ACK should drive SDA low
        
        i2c_stop();
        #10;
    end
endtask

// Test 9: Read data complete with invalid address
task test_read_invalid_address();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing read with invalid address...");
        
        // Preload memory at address 15
        dut.mem[15] = 8'h77;
        mem_expected[15] = 8'h77;
        
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack); // Address + read
        read_byte(data, 1'b1); // Read data, ACK to continue
        
        if (data !== 8'h77) begin
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - Expected 77, got %h", data);
        end
        
        // Next read should be invalid (address 16)
        read_byte(data, 1'b1);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_invalid - Expected no ACK for invalid address");
        end
        
        i2c_stop();
        #10;
    end
endtask

// Main test sequence
initial begin
    $display("Starting I2C slave model tests...");
    
    // Initialize
    scl = 1;
    sda_drive = 1'b1;
    #10;
    
    // Run all tests
    test_start_stop_detection();
    test_address_write();
    test_address_read();
    test_address_mismatch();
    test_out_of_range_address();
    test_read_continue_stop();
    test_write_continue();
    test_sda_output_control();
    test_read_invalid_address();
    
    // Final check - verify all expected memory values
    for (int i = 0; i < 16; i++) begin
        if (dut.mem[i] !== mem_expected[i]) begin
            $fatal(1, "FAIL: Memory mismatch at address %0d - Expected %h, got %h", 
                   i, mem_expected[i], dut.mem[i]);
        end
    end
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
