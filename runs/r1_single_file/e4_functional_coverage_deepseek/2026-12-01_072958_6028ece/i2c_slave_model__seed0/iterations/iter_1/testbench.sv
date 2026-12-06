`timescale 1ns/1ps

module tb_i2c_slave_model;

// DUT interface
logic scl = 1;
wire sda;
logic sda_drive = 1'b1; // 1 = release, 0 = drive low
assign sda = sda_drive ? 1'bz : 1'b0;

// DUT instantiation
i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
);

// Testbench signals
logic [7:0] mem_expected [0:15];
logic [7:0] mem_adr_expected;
logic [7:0] sr_expected;
logic [2:0] state_expected;
logic [2:0] bit_cnt_expected;
logic sda_o_expected;
logic sta_expected, sto_expected;
logic my_adr_expected;
logic [7:0] mem_do_expected;
logic [7:0] rw_expected;

// Internal DUT signals for observation (via hierarchical reference)
wire [7:0] mem_dut [0:15];
wire [7:0] mem_adr_dut;
wire [7:0] sr_dut;
wire [2:0] state_dut;
wire [2:0] bit_cnt_dut;
wire sda_o_dut;
wire sta_dut, sto_dut;
wire my_adr_dut;
wire [7:0] mem_do_dut;
wire [7:0] rw_dut;

// Use generate loop for unpacked array continuous assignment
genvar g;
generate
    for (g = 0; g < 16; g++) begin : mem_assign
        assign mem_dut[g] = dut.mem[g];
    end
endgenerate

assign mem_adr_dut = dut.mem_adr;
assign sr_dut = dut.sr;
assign state_dut = dut.state;
assign bit_cnt_dut = dut.bit_cnt;
assign sda_o_dut = dut.sda_o;
assign sta_dut = dut.sta;
assign sto_dut = dut.sto;
assign my_adr_dut = dut.my_adr;
assign mem_do_dut = dut.mem_do;
assign rw_dut = dut.rw;

// Task to generate clock pulses
task clock_pulse;
    begin
        scl = 0;
        #5;
        scl = 1;
        #5;
    end
endtask

// Task to generate start condition (SDA falls while SCL high)
task send_start;
    begin
        // Ensure SCL is high
        scl = 1;
        #2;
        // SDA high first
        sda_drive = 1'b1;
        #2;
        // SDA falls while SCL high
        sda_drive = 1'b0;
        #2;
        // Now SCL can go low
        scl = 0;
        #2;
    end
endtask

// Task to generate stop condition (SDA rises while SCL high)
task send_stop;
    begin
        // Ensure SCL is high
        scl = 1;
        #2;
        // SDA low first
        sda_drive = 1'b0;
        #2;
        // SDA rises while SCL high
        sda_drive = 1'b1;
        #2;
        // Now SCL can go low
        scl = 0;
        #2;
    end
endtask

// Task to send a byte on I2C bus
task send_byte(input [7:0] data, input bit send_ack);
    integer i;
    begin
        // Send 8 data bits MSB first
        for (i = 7; i >= 0; i--) begin
            scl = 0;
            #2;
            sda_drive = data[i];
            #2;
            scl = 1;
            #2;
        end
        // ACK/NACK bit
        scl = 0;
        #2;
        sda_drive = send_ack ? 1'b0 : 1'b1;
        #2;
        scl = 1;
        #2;
        scl = 0;
        #2;
        sda_drive = 1'b1; // Release
        #2;
    end
endtask

// Task to read a byte from I2C bus
task read_byte(output [7:0] data, input bit send_ack);
    integer i;
    begin
        data = 8'h00;
        // Read 8 data bits MSB first
        for (i = 7; i >= 0; i--) begin
            scl = 0;
            #2;
            sda_drive = 1'b1; // Release for slave to drive
            #2;
            scl = 1;
            #2;
            data[i] = sda;
        end
        // ACK/NACK bit
        scl = 0;
        #2;
        sda_drive = send_ack ? 1'b0 : 1'b1;
        #2;
        scl = 1;
        #2;
        scl = 0;
        #2;
        sda_drive = 1'b1;
        #2;
    end
endtask

// Check tasks
task check_state(input [2:0] expected, input string msg);
    begin
        if (state_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected state %0d, got %0d", msg, expected, state_dut);
        end
    end
endtask

task check_sda_o(input logic expected, input string msg);
    begin
        if (sda_o_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected sda_o %0d, got %0d", msg, expected, sda_o_dut);
        end
    end
endtask

task check_bit_cnt(input [2:0] expected, input string msg);
    begin
        if (bit_cnt_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected bit_cnt %0d, got %0d", msg, expected, bit_cnt_dut);
        end
    end
endtask

task check_mem_adr(input [7:0] expected, input string msg);
    begin
        if (mem_adr_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected mem_adr %0d, got %0d", msg, expected, mem_adr_dut);
        end
    end
endtask

task check_mem(input [7:0] addr, input [7:0] expected, input string msg);
    begin
        if (mem_dut[addr] !== expected) begin
            $fatal(1, "FAIL: %s - mem[%0d] expected %0h, got %0h", msg, addr, expected, mem_dut[addr]);
        end
    end
endtask

task check_sr(input [7:0] expected, input string msg);
    begin
        if (sr_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected sr %0h, got %0h", msg, expected, sr_dut);
        end
    end
endtask

task check_sta_sto(input logic exp_sta, input logic exp_sto, input string msg);
    begin
        if (sta_dut !== exp_sta || sto_dut !== exp_sto) begin
            $fatal(1, "FAIL: %s - expected sta=%0d sto=%0d, got sta=%0d sto=%0d", msg, exp_sta, exp_sto, sta_dut, sto_dut);
        end
    end
endtask

task check_my_adr(input logic expected, input string msg);
    begin
        if (my_adr_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected my_adr %0d, got %0d", msg, expected, my_adr_dut);
        end
    end
endtask

task check_mem_do(input [7:0] expected, input string msg);
    begin
        if (mem_do_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected mem_do %0h, got %0h", msg, expected, mem_do_dut);
        end
    end
endtask

task check_rw(input logic expected, input string msg);
    begin
        if (rw_dut !== expected) begin
            $fatal(1, "FAIL: %s - expected rw %0d, got %0d", msg, expected, rw_dut);
        end
    end
endtask

// Initialize expected memory
initial begin
    integer i;
    for (i = 0; i < 16; i++) begin
        mem_expected[i] = 8'h00;
    end
end

// Test sequence
initial begin
    integer i;
    logic [7:0] read_data;
    
    // Initialize
    sda_drive = 1'b1;
    scl = 1;
    #20;
    
    // ============ [REQ_START_STOP_DETECTION] ============
    // Test start detection
    $display("Test: start_detected");
    send_start();
    #5;
    check_sta_sto(1'b1, 1'b0, "[REQ_START_STOP_DETECTION] start_detected");
    check_state(dut.idle, "[REQ_START_STOP_DETECTION] start_detected state");
    check_sda_o(1'b1, "[REQ_START_STOP_DETECTION] start_detected sda_o");
    
    // Test stop detection
    $display("Test: stop_detected");
    send_stop();
    #5;
    check_sta_sto(1'b0, 1'b1, "[REQ_START_STOP_DETECTION] stop_detected");
    check_state(dut.idle, "[REQ_START_STOP_DETECTION] stop_detected state");
    check_sda_o(1'b1, "[REQ_START_STOP_DETECTION] stop_detected sda_o");
    
    // Test low clock data zero (no start/stop)
    $display("Test: low_clock_data_zero");
    scl = 0;
    sda_drive = 1'b0;
    #5;
    check_sta_sto(1'b0, 1'b0, "[REQ_START_STOP_DETECTION] low_clock_data_zero");
    
    // Test low clock data one (no start/stop)
    $display("Test: low_clock_data_one");
    sda_drive = 1'b1;
    #5;
    check_sta_sto(1'b0, 1'b0, "[REQ_START_STOP_DETECTION] low_clock_data_one");
    
    // ============ [REQ_RESET_ON_START_STOP] ============
    // Test start reset
    $display("Test: start_reset");
    send_start();
    #5;
    check_state(dut.idle, "[REQ_RESET_ON_START_STOP] start_reset");
    check_sda_o(1'b1, "[REQ_RESET_ON_START_STOP] start_reset sda_o");
    // bit_cnt is loaded with 7 (not reset to 0) per DUT behavior
    check_bit_cnt(3'b111, "[REQ_RESET_ON_START_STOP] start_reset bit_cnt");
    
    // Test stop reset
    $display("Test: stop_reset");
    send_stop();
    #5;
    check_state(dut.idle, "[REQ_RESET_ON_START_STOP] stop_reset");
    check_sda_o(1'b1, "[REQ_RESET_ON_START_STOP] stop_reset sda_o");
    check_bit_cnt(3'b111, "[REQ_RESET_ON_START_STOP] stop_reset bit_cnt");
    
    // ============ [REQ_ADDRESS_RECOGNITION] ============
    // Test address match write
    $display("Test: address_match_write");
    send_start();
    send_byte(8'h20, 1'b1); // 0x20 = 001_0000_0 (write)
    #5;
    check_my_adr(1'b1, "[REQ_ADDRESS_RECOGNITION] address_match_write");
    check_state(dut.slave_ack, "[REQ_ADDRESS_RECOGNITION] address_match_write state");
    check_rw(1'b0, "[REQ_ADDRESS_RECOGNITION] address_match_write rw");
    check_sda_o(1'b0, "[REQ_ADDRESS_RECOGNITION] address_match_write ack");
    
    // Test address match read
    $display("Test: address_match_read");
    send_stop();
    send_start();
    send_byte(8'h21, 1'b1); // 0x21 = 001_0000_1 (read)
    #5;
    check_my_adr(1'b1, "[REQ_ADDRESS_RECOGNITION] address_match_read");
    check_state(dut.slave_ack, "[REQ_ADDRESS_RECOGNITION] address_match_read state");
    check_rw(1'b1, "[REQ_ADDRESS_RECOGNITION] address_match_read rw");
    check_sda_o(1'b0, "[REQ_ADDRESS_RECOGNITION] address_match_read ack");
    
    // Test address mismatch
    $display("Test: address_mismatch");
    send_stop();
    send_start();
    send_byte(8'h30, 1'b1); // 0x30 = 001_1000_0 (different address)
    #5;
    check_my_adr(1'b0, "[REQ_ADDRESS_RECOGNITION] address_mismatch");
    check_state(dut.idle, "[REQ_ADDRESS_RECOGNITION] address_mismatch state");
    
    // ============ [REQ_READ_DATA_PRELOAD] ============
    // Setup memory for read
    mem_expected[0] = 8'hA5;
    dut.mem[0] = 8'hA5;
    
    $display("Test: read_preload");
    send_stop();
    send_start();
    send_byte(8'h21, 1'b1); // Read operation
    #5;
    check_mem_do(8'hA5, "[REQ_READ_DATA_PRELOAD] read_preload");
    
    // ============ [REQ_SLAVE_ACK_STATE] ============
    // Test read after ack
    $display("Test: read_after_ack");
    // Already in slave_ack state from previous test
    #5;
    check_state(dut.data, "[REQ_SLAVE_ACK_STATE] read_after_ack");
    check_bit_cnt(3'b000, "[REQ_SLAVE_ACK_STATE] read_after_ack bit_cnt");
    
    // Test write after ack
    $display("Test: write_after_ack");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write operation
    #5;
    check_state(dut.get_mem_adr, "[REQ_SLAVE_ACK_STATE] write_after_ack");
    check_bit_cnt(3'b000, "[REQ_SLAVE_ACK_STATE] write_after_ack bit_cnt");
    
    // ============ [REQ_MEMORY_ADDRESS_RECEPTION] ============
    // Test implemented memory address
    $display("Test: implemented_memory_address");
    send_byte(8'h05, 1'b1); // Memory address 5
    #5;
    check_mem_adr(8'h05, "[REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address");
    check_state(dut.gma_ack, "[REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address state");
    check_sda_o(1'b0, "[REQ_MEMORY_ADDRESS_RECEPTION] implemented_memory_address ack");
    
    // Test acknowledged out of range address
    $display("Test: acknowledged_out_of_range_address");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write
    send_byte(8'h0F, 1'b1); // Address 15 (valid)
    #5;
    check_mem_adr(8'h0F, "[REQ_MEMORY_ADDRESS_RECEPTION] acknowledged_out_of_range_address");
    check_state(dut.gma_ack, "[REQ_MEMORY_ADDRESS_RECEPTION] acknowledged_out_of_range_address state");
    
    // Test rejected address
    $display("Test: rejected_address");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write
    send_byte(8'h10, 1'b1); // Address 16 (out of range)
    #5;
    check_mem_adr(8'h10, "[REQ_MEMORY_ADDRESS_RECEPTION] rejected_address");
    check_state(dut.idle, "[REQ_MEMORY_ADDRESS_RECEPTION] rejected_address state");
    
    // ============ [REQ_GMA_ACK_STATE] ============
    $display("Test: gma_ack_active");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write
    send_byte(8'h03, 1'b1); // Address 3
    #5;
    check_state(dut.data, "[REQ_GMA_ACK_STATE] gma_ack_active");
    check_bit_cnt(3'b000, "[REQ_GMA_ACK_STATE] gma_ack_active bit_cnt");
    
    // ============ [REQ_WRITE_DATA_STORAGE] ============
    // Test write data in progress
    $display("Test: write_data_in_progress");
    send_byte(8'h55, 1'b1); // Data byte
    #5;
    check_state(dut.data_ack, "[REQ_WRITE_DATA_STORAGE] write_data_in_progress");
    
    // Test write data complete
    $display("Test: write_data_complete");
    #5;
    check_mem(8'h03, 8'h55, "[REQ_WRITE_DATA_STORAGE] write_data_complete");
    check_mem_adr(8'h04, "[REQ_WRITE_DATA_STORAGE] write_data_complete mem_adr");
    mem_expected[3] = 8'h55;
    
    // ============ [REQ_READ_DATA_SHIFT_OUT] ============
    // Setup for read
    mem_expected[4] = 8'hAA;
    dut.mem[4] = 8'hAA;
    
    $display("Test: read_data_shift");
    send_stop();
    send_start();
    send_byte(8'h21, 1'b1); // Read
    send_byte(8'h04, 1'b1); // Address 4
    #5;
    // Now in data state, read first byte
    read_byte(read_data, 1'b1); // ACK
    #5;
    check_mem_do(8'hAA, "[REQ_READ_DATA_SHIFT_OUT] read_data_shift");
    check_state(dut.data_ack, "[REQ_READ_DATA_SHIFT_OUT] read_data_shift state");
    
    // Test read data complete valid
    $display("Test: read_data_complete_valid");
    #5;
    check_mem_adr(8'h05, "[REQ_READ_DATA_SHIFT_OUT] read_data_complete_valid");
    
    // Test read data complete invalid
    $display("Test: read_data_complete_invalid");
    // Continue reading until address goes out of range
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    // Now address should be out of range
    check_mem_adr(8'h10, "[REQ_READ_DATA_SHIFT_OUT] read_data_complete_invalid");
    
    // ============ [REQ_DATA_ACK_STATE] ============
    // Test read continue
    $display("Test: read_continue");
    send_stop();
    send_start();
    send_byte(8'h21, 1'b1); // Read
    send_byte(8'h00, 1'b1); // Address 0
    #5;
    read_byte(read_data, 1'b1); // ACK
    #5;
    check_state(dut.data, "[REQ_DATA_ACK_STATE] read_continue");
    
    // Test read stop
    $display("Test: read_stop");
    read_byte(read_data, 1'b0); // NACK
    #5;
    check_state(dut.idle, "[REQ_DATA_ACK_STATE] read_stop");
    
    // Test write continue
    $display("Test: write_continue");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write
    send_byte(8'h01, 1'b1); // Address 1
    send_byte(8'h11, 1'b1); // Data
    #5;
    check_state(dut.data, "[REQ_DATA_ACK_STATE] write_continue");
    mem_expected[1] = 8'h11;
    
    // ============ [REQ_SDA_OUTPUT_CONTROL] ============
    // Test sda driven low
    $display("Test: sda_driven_low");
    send_stop();
    send_start();
    send_byte(8'h20, 1'b1); // Write
    #5;
    check_sda_o(1'b0, "[REQ_SDA_OUTPUT_CONTROL] sda_driven_low");
    
    // Test sda released
    $display("Test: sda_released");
    send_stop();
    #5;
    check_sda_o(1'b1, "[REQ_SDA_OUTPUT_CONTROL] sda_released");
    
    // Cleanup
    send_stop();
    #20;
    
    $display("ALL TESTS PASSED");
    $finish;
end

// Monitor for unexpected failures
initial begin
    #200000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
