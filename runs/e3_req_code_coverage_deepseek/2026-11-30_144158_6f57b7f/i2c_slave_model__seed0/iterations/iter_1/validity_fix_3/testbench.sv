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

// SDA tri-state driver
assign sda = sda_drive ? 1'bz : 1'b0;

// Testbench control
logic [7:0] mem_model [0:15]; // Expected memory model

// I2C transaction tasks
task i2c_start();
    @(negedge scl);
    sda_drive = 1'b1;
    #1;
    sda_drive = 1'b0;
    #1;
    scl = 1;
    #2;
endtask

task i2c_stop();
    @(negedge scl);
    sda_drive = 1'b0;
    #1;
    scl = 1;
    #1;
    sda_drive = 1'b1;
    #2;
endtask

task i2c_write_bit(logic bit_val);
    @(negedge scl);
    sda_drive = bit_val ? 1'b1 : 1'b0;
    #1;
    scl = 1;
    #2;
endtask

task i2c_read_bit(output logic bit_val);
    @(negedge scl);
    sda_drive = 1'b1;
    #1;
    scl = 1;
    #1;
    bit_val = sda;
    #1;
endtask

task i2c_write_byte(input [7:0] data, output logic ack);
    for (int i = 7; i >= 0; i--) begin
        i2c_write_bit(data[i]);
    end
    i2c_read_bit(ack);
endtask

task i2c_read_byte(output [7:0] data, input logic ack_bit);
    data = 8'h00;
    for (int i = 7; i >= 0; i--) begin
        logic bit_val;
        i2c_read_bit(bit_val);
        data[i] = bit_val;
    end
    i2c_write_bit(ack_bit);
endtask

// Reset DUT state to idle with proper synchronization
task reset_dut();
    // Ensure SCL is low first
    scl = 0;
    sda_drive = 1'b1;
    #5;
    // Force a start condition to reset FSM
    scl = 1;
    #1;
    sda_drive = 1'b0;
    #2;
    scl = 0;
    #2;
    // Force a stop condition
    scl = 1;
    #1;
    sda_drive = 1'b1;
    #2;
    scl = 0;
    #5;
    // Clear start/stop detection flags by driving SCL low with SDA low
    sda_drive = 1'b0;
    #2;
    scl = 0;
    #2;
    sda_drive = 1'b1;
    #2;
    // Verify reset state - only check FSM state and SDA output
    if (dut.state !== dut.idle || dut.sda_o !== 1'b1) begin
        $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: reset_dut failed - state=%b sda_o=%b", 
               dut.state, dut.sda_o);
    end
endtask

// Test scenarios
initial begin
    // Initialize memory model
    for (int i = 0; i < 16; i++) mem_model[i] = 8'h00;
    
    // Test 1: Start detection [REQ_START_STOP_DETECTION]
    begin
        reset_dut();
        scl = 1;
        sda_drive = 1'b1;
        #2;
        sda_drive = 1'b0; // Start condition
        #2;
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0 || dut.i2c_reset !== 1'b1)
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - sta=%b sto=%b reset=%b", dut.sta, dut.sto, dut.i2c_reset);
        #2;
    end
    
    // Test 2: Stop detection [REQ_START_STOP_DETECTION]
    begin
        reset_dut();
        scl = 1;
        sda_drive = 1'b0;
        #2;
        sda_drive = 1'b1; // Stop condition
        #2;
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0 || dut.i2c_reset !== 1'b1)
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - sta=%b sto=%b reset=%b", dut.sta, dut.sto, dut.i2c_reset);
        #2;
    end
    
    // Test 3: Low clock data zero [REQ_START_STOP_DETECTION]
    begin
        reset_dut();
        // Ensure both sta and sto are cleared by first doing a start condition
        scl = 1;
        sda_drive = 1'b1;
        #2;
        sda_drive = 1'b0; // Start condition clears sto
        #2;
        scl = 0;
        sda_drive = 1'b0;
        #2;
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0)
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_zero - sta=%b sto=%b", dut.sta, dut.sto);
        #2;
    end
    
    // Test 4: Low clock data one [REQ_START_STOP_DETECTION]
    begin
        reset_dut();
        // Ensure both sta and sto are cleared by first doing a start condition
        scl = 1;
        sda_drive = 1'b1;
        #2;
        sda_drive = 1'b0; // Start condition clears sto
        #2;
        scl = 0;
        sda_drive = 1'b1;
        #2;
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0)
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_one - sta=%b sto=%b", dut.sta, dut.sto);
        #2;
    end
    
    // Test 5: Start reset [REQ_RESET_ON_START_STOP]
    begin
        reset_dut();
        i2c_start();
        #2;
        if (dut.state !== dut.idle || dut.sda_o !== 1'b1 || dut.ld !== 1'b1)
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - state=%b sda_o=%b ld=%b", dut.state, dut.sda_o, dut.ld);
        #2;
    end
    
    // Test 6: Stop reset [REQ_RESET_ON_START_STOP]
    begin
        reset_dut();
        i2c_stop();
        #2;
        if (dut.state !== dut.idle || dut.sda_o !== 1'b1 || dut.ld !== 1'b1)
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - state=%b sda_o=%b ld=%b", dut.state, dut.sda_o, dut.ld);
        #2;
    end
    
    // Test 7: Address match write [REQ_ADDRESS_RECOGNITION]
    begin
        logic ack;
        reset_dut();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack); // Write operation
        #2;
        if (dut.my_adr !== 1'b1 || dut.state !== dut.slave_ack || dut.rw !== 1'b0)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - my_adr=%b state=%b rw=%b", dut.my_adr, dut.state, dut.rw);
        if (ack !== 1'b0)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - no ACK");
        #2;
    end
    
    // Test 8: Address match read [REQ_ADDRESS_RECOGNITION]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack); // Read operation
        #2;
        if (dut.my_adr !== 1'b1 || dut.state !== dut.slave_ack || dut.rw !== 1'b1)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - my_adr=%b state=%b rw=%b", dut.my_adr, dut.state, dut.rw);
        if (ack !== 1'b0)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - no ACK");
        #2;
    end
    
    // Test 9: Address mismatch [REQ_ADDRESS_RECOGNITION]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0001, 1'b0}, ack); // Different address
        #2;
        if (dut.my_adr !== 1'b0 || dut.state !== dut.idle)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - my_adr=%b state=%b", dut.my_adr, dut.state);
        if (ack !== 1'b1)
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - ACK should not be sent");
        #2;
    end
    
    // Test 10: Read data preload [REQ_READ_DATA_PRELOAD]
    begin
        logic ack;
        reset_dut();
        mem_model[5] = 8'hA5;
        // Write to memory first
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h05, ack); // Memory address 5
        i2c_write_byte(8'hA5, ack); // Data
        i2c_stop();
        
        // Now read
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        #2;
        if (dut.mem_do !== 8'hA5)
            $fatal(1, "FAIL [REQ_READ_DATA_PRELOAD]: read_preload - mem_do=%h expected A5", dut.mem_do);
        #2;
    end
    
    // Test 11: Read after ack [REQ_SLAVE_ACK_STATE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        #2;
        if (dut.state !== dut.data || dut.bit_cnt !== 3'b111)
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - state=%b bit_cnt=%b", dut.state, dut.bit_cnt);
        #2;
    end
    
    // Test 12: Write after ack [REQ_SLAVE_ACK_STATE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        #2;
        if (dut.state !== dut.get_mem_adr || dut.bit_cnt !== 3'b111)
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: write_after_ack - state=%b bit_cnt=%b", dut.state, dut.bit_cnt);
        #2;
    end
    
    // Test 13: Implemented memory address [REQ_MEMORY_ADDRESS_RECEPTION]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h0A, ack); // Valid address
        #2;
        if (dut.mem_adr !== 8'h0A || dut.state !== dut.gma_ack)
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - mem_adr=%h state=%b", dut.mem_adr, dut.state);
        if (ack !== 1'b0)
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - no ACK");
        #2;
    end
    
    // Test 14: Acknowledged out of range address [REQ_MEMORY_ADDRESS_RECEPTION]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h0F, ack); // Boundary address
        #2;
        if (ack !== 1'b0)
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: acknowledged_out_of_range_address - no ACK for 0x0F");
        #2;
    end
    
    // Test 15: Rejected address [REQ_MEMORY_ADDRESS_RECEPTION]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h10, ack); // Out of range
        #2;
        if (ack !== 1'b1)
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: rejected_address - ACK should not be sent for 0x10");
        #2;
    end
    
    // Test 16: GMA ack active [REQ_GMA_ACK_STATE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h03, ack);
        #2;
        if (dut.state !== dut.data || dut.bit_cnt !== 3'b111)
            $fatal(1, "FAIL [REQ_GMA_ACK_STATE]: gma_ack_active - state=%b bit_cnt=%b", dut.state, dut.bit_cnt);
        #2;
    end
    
    // Test 17: Write data complete [REQ_WRITE_DATA_STORAGE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h02, ack);
        i2c_write_byte(8'h55, ack); // Data
        #2;
        if (dut.mem[2] !== 8'h55 || dut.state !== dut.data_ack || dut.mem_adr !== 8'h03)
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - mem[2]=%h state=%b mem_adr=%h", dut.mem[2], dut.state, dut.mem_adr);
        mem_model[2] = 8'h55;
        #2;
    end
    
    // Test 18: Write data in progress [REQ_WRITE_DATA_STORAGE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h04, ack);
        // Send partial byte
        i2c_write_bit(1'b1);
        i2c_write_bit(1'b0);
        i2c_write_bit(1'b1);
        i2c_write_bit(1'b0);
        #2;
        if (dut.state !== dut.data)
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_in_progress - state=%b", dut.state);
        // Complete the byte
        i2c_write_bit(1'b1);
        i2c_write_bit(1'b0);
        i2c_write_bit(1'b1);
        i2c_write_bit(1'b0);
        i2c_read_bit(ack);
        #2;
        if (dut.mem[4] !== 8'hAA || dut.state !== dut.data_ack)
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_in_progress - mem[4]=%h state=%b", dut.mem[4], dut.state);
        mem_model[4] = 8'hAA;
        #2;
    end
    
    // Test 19: Read data shift [REQ_READ_DATA_SHIFT_OUT]
    begin
        logic ack;
        logic [7:0] read_data;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        // Read first bit
        i2c_read_bit(ack);
        #2;
        if (dut.sr[7] !== mem_model[0][7])
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - sr[7]=%b expected %b", dut.sr[7], mem_model[0][7]);
        // Complete byte read
        for (int i = 6; i >= 0; i--) begin
            logic bit_val;
            i2c_read_bit(bit_val);
            read_data[i] = bit_val;
        end
        i2c_write_bit(1'b1); // NACK
        #2;
        if (dut.state !== dut.data_ack)
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - state=%b", dut.state);
        #2;
    end
    
    // Test 20: Read data complete valid [REQ_READ_DATA_SHIFT_OUT]
    begin
        logic ack;
        logic [7:0] read_data;
        reset_dut();
        mem_model[1] = 8'h3C;
        // Write to memory first
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h01, ack);
        i2c_write_byte(8'h3C, ack);
        i2c_stop();
        
        // Read
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        i2c_read_byte(read_data, 1'b1); // NACK
        #2;
        if (read_data !== 8'h3C || dut.state !== dut.data_ack)
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - data=%h state=%b", read_data, dut.state);
        #2;
    end
    
    // Test 21: Read data complete invalid [REQ_READ_DATA_SHIFT_OUT]
    begin
        logic ack;
        logic [7:0] read_data;
        reset_dut();
        // Read from address 15 (valid) then 16 (invalid)
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h0F, ack);
        i2c_stop();
        
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        i2c_read_byte(read_data, 1'b1); // NACK
        #2;
        if (dut.mem_adr !== 8'h10)
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_invalid - mem_adr=%h", dut.mem_adr);
        #2;
    end
    
    // Test 22: Read continue [REQ_DATA_ACK_STATE]
    begin
        logic ack;
        logic [7:0] read_data;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        i2c_read_byte(read_data, 1'b0); // ACK to continue
        #2;
        if (dut.state !== dut.data)
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_continue - state=%b", dut.state);
        #2;
    end
    
    // Test 23: Read stop [REQ_DATA_ACK_STATE]
    begin
        logic ack;
        logic [7:0] read_data;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b1}, ack);
        i2c_read_byte(read_data, 1'b1); // NACK to stop
        #2;
        if (dut.state !== dut.idle)
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_stop - state=%b", dut.state);
        #2;
    end
    
    // Test 24: Write continue [REQ_DATA_ACK_STATE]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        i2c_write_byte(8'h06, ack);
        i2c_write_byte(8'h11, ack);
        #2;
        if (dut.state !== dut.data)
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: write_continue - state=%b", dut.state);
        mem_model[6] = 8'h11;
        #2;
    end
    
    // Test 25: SDA driven low [REQ_SDA_OUTPUT_CONTROL]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        i2c_start();
        i2c_write_byte({7'b001_0000, 1'b0}, ack);
        #2;
        if (dut.sda_o !== 1'b0 || sda !== 1'b0)
            $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_driven_low - sda_o=%b sda=%b", dut.sda_o, sda);
        #2;
    end
    
    // Test 26: SDA released [REQ_SDA_OUTPUT_CONTROL]
    begin
        logic ack;
        reset_dut();
        i2c_stop();
        #2;
        if (dut.sda_o !== 1'b1 || sda !== 1'bz)
            $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_released - sda_o=%b sda=%b", dut.sda_o, sda);
        #2;
    end
    
    // Final stop
    i2c_stop();
    
    $display("ALL TESTS PASSED");
    $finish;
end

endmodule
