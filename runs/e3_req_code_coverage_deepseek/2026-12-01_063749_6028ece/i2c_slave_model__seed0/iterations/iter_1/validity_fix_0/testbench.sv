`timescale 1ns/1ps

module i2c_slave_model_tb;
    // DUT interface
    logic scl = 1;
    wire sda;
    logic sda_drive = 1'bz;
    
    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
        .scl(scl),
        .sda(sda)
    );
    
    // Testbench signals
    assign sda = sda_drive;
    
    // Internal DUT signals for monitoring (via hierarchical reference)
    logic [7:0] mem [0:15];
    logic [7:0] mem_adr;
    logic [7:0] mem_do;
    logic sta, d_sta, sto, d_sto;
    logic [7:0] sr;
    logic rw;
    logic my_adr;
    logic i2c_reset;
    logic [2:0] bit_cnt;
    logic acc_done;
    logic ld;
    logic sda_o;
    logic sda_dly;
    logic [2:0] state;
    
    // Monitor DUT internal signals
    assign mem = dut.mem;
    assign mem_adr = dut.mem_adr;
    assign mem_do = dut.mem_do;
    assign sta = dut.sta;
    assign d_sta = dut.d_sta;
    assign sto = dut.sto;
    assign d_sto = dut.d_sto;
    assign sr = dut.sr;
    assign rw = dut.rw;
    assign my_adr = dut.my_adr;
    assign i2c_reset = dut.i2c_reset;
    assign bit_cnt = dut.bit_cnt;
    assign acc_done = dut.acc_done;
    assign ld = dut.ld;
    assign sda_o = dut.sda_o;
    assign sda_dly = dut.sda_dly;
    assign state = dut.state;
    
    // Test control
    int test_count = 0;
    int error_count = 0;
    
    // Task: Initialize bus
    task automatic init_bus();
        scl = 1;
        sda_drive = 1'bz;
        #10;
    endtask
    
    // Task: Generate start condition
    task automatic start_condition();
        sda_drive = 1'b1;
        #1;
        scl = 1;
        #1;
        sda_drive = 1'b0;
        #1;
        scl = 0;
        #1;
    endtask
    
    // Task: Generate stop condition
    task automatic stop_condition();
        sda_drive = 1'b0;
        #1;
        scl = 1;
        #1;
        sda_drive = 1'b1;
        #1;
        scl = 0;
        #1;
    endtask
    
    // Task: Send one bit
    task automatic send_bit(input bit bit_val);
        sda_drive = bit_val ? 1'bz : 1'b0;
        #1;
        scl = 1;
        #2;
        scl = 0;
        #1;
    endtask
    
    // Task: Send byte
    task automatic send_byte(input [7:0] byte_val);
        for (int i = 7; i >= 0; i--) begin
            send_bit(byte_val[i]);
        end
    endtask
    
    // Task: Read one bit (returns value)
    task automatic read_bit(output bit bit_val);
        sda_drive = 1'bz;
        #1;
        scl = 1;
        #2;
        bit_val = sda;
        scl = 0;
        #1;
    endtask
    
    // Task: Read byte
    task automatic read_byte(output [7:0] byte_val);
        bit bit_val;
        byte_val = 8'h00;
        for (int i = 7; i >= 0; i--) begin
            read_bit(bit_val);
            byte_val[i] = bit_val;
        end
    endtask
    
    // Task: Send ACK
    task automatic send_ack();
        sda_drive = 1'b0;
        #1;
        scl = 1;
        #2;
        scl = 0;
        #1;
        sda_drive = 1'bz;
    endtask
    
    // Task: Send NACK
    task automatic send_nack();
        sda_drive = 1'bz;
        #1;
        scl = 1;
        #2;
        scl = 0;
        #1;
    endtask
    
    // Task: Check SDA low
    task automatic check_sda_low(input string msg);
        #1;
        if (sda !== 0) begin
            $fatal(1, "FAIL: %s - SDA should be low", msg);
        end
    endtask
    
    // Task: Check SDA high
    task automatic check_sda_high(input string msg);
        #1;
        if (sda !== 1) begin
            $fatal(1, "FAIL: %s - SDA should be high", msg);
        end
    endtask
    
    // Task: Check SDA released (high-Z)
    task automatic check_sda_released(input string msg);
        #1;
        if (sda !== 1'bz) begin
            $fatal(1, "FAIL: %s - SDA should be released", msg);
        end
    endtask
    
    // Task: Wait for DUT to settle
    task automatic wait_settle();
        #5;
    endtask
    
    // Test: Start/Stop detection
    task automatic test_start_stop_detection();
        $display("Testing start/stop detection [REQ_START_STOP_DETECTION]");
        
        // Test start detection
        init_bus();
        start_condition();
        wait_settle();
        if (dut.sta !== 1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - sta not set");
        if (dut.sto !== 0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - sto not cleared");
        if (dut.i2c_reset !== 1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - i2c_reset not asserted");
        
        // Test stop detection
        init_bus();
        stop_condition();
        wait_settle();
        if (dut.sto !== 1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - sto not set");
        if (dut.sta !== 0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - sta not cleared");
        if (dut.i2c_reset !== 1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - i2c_reset not asserted");
        
        // Test low clock data zero (no start/stop)
        init_bus();
        scl = 0;
        sda_drive = 1'b0;
        #5;
        if (dut.sta !== 0 || dut.sto !== 0) 
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_zero - false start/stop detected");
        
        // Test low clock data one (no start/stop)
        init_bus();
        scl = 0;
        sda_drive = 1'bz;
        #5;
        if (dut.sta !== 0 || dut.sto !== 0) 
            $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_one - false start/stop detected");
        
        $display("  Start/stop detection tests passed");
    endtask
    
    // Test: Reset on start/stop
    task automatic test_reset_on_start_stop();
        $display("Testing reset on start/stop [REQ_RESET_ON_START_STOP]");
        
        // Test start reset
        init_bus();
        // Put DUT in non-idle state first
        start_condition();
        send_byte(8'hA0); // Address with write bit
        wait_settle();
        if (dut.state !== dut.slave_ack) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - DUT not in slave_ack state");
        
        // Now send start again
        start_condition();
        wait_settle();
        if (dut.state !== dut.idle) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - state not reset to idle");
        if (dut.sda_o !== 1) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - sda_o not released");
        if (dut.ld !== 1) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - ld not asserted");
        
        // Test stop reset
        init_bus();
        start_condition();
        send_byte(8'hA0);
        wait_settle();
        stop_condition();
        wait_settle();
        if (dut.state !== dut.idle) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - state not reset to idle");
        if (dut.sda_o !== 1) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - sda_o not released");
        if (dut.ld !== 1) 
            $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - ld not asserted");
        
        $display("  Reset on start/stop tests passed");
    endtask
    
    // Test: Address recognition
    task automatic test_address_recognition();
        $display("Testing address recognition [REQ_ADDRESS_RECOGNITION]");
        
        // Test address match with read
        init_bus();
        start_condition();
        send_byte(8'hA1); // Address 0x50 with read bit
        wait_settle();
        if (dut.my_adr !== 1) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - my_adr not set");
        if (dut.state !== dut.slave_ack) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - not in slave_ack state");
        if (dut.rw !== 1) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - rw not set to read");
        check_sda_low("address_match_read - SDA not low for ACK");
        
        // Test address match with write
        init_bus();
        start_condition();
        send_byte(8'hA0); // Address 0x50 with write bit
        wait_settle();
        if (dut.my_adr !== 1) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - my_adr not set");
        if (dut.state !== dut.slave_ack) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - not in slave_ack state");
        if (dut.rw !== 0) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - rw not set to write");
        check_sda_low("address_match_write - SDA not low for ACK");
        
        // Test address mismatch
        init_bus();
        start_condition();
        send_byte(8'hB0); // Different address
        wait_settle();
        if (dut.my_adr !== 0) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - my_adr should be 0");
        if (dut.state === dut.slave_ack) 
            $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - should not be in slave_ack state");
        
        $display("  Address recognition tests passed");
    endtask
    
    // Test: Read data preload
    task automatic test_read_data_preload();
        $display("Testing read data preload [REQ_READ_DATA_PRELOAD]");
        
        init_bus();
        // Write some data first
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        send_byte(8'h00); // Memory address
        send_ack();
        send_byte(8'hAB); // Data
        send_ack();
        stop_condition();
        
        // Now read
        init_bus();
        start_condition();
        send_byte(8'hA1); // Read address
        wait_settle();
        if (dut.mem_do !== 8'hAB) 
            $fatal(1, "FAIL [REQ_READ_DATA_PRELOAD]: read_preload - mem_do not preloaded with data");
        
        $display("  Read data preload test passed");
    endtask
    
    // Test: Slave ACK state transitions
    task automatic test_slave_ack_state();
        $display("Testing slave ACK state [REQ_SLAVE_ACK_STATE]");
        
        // Test read after ACK
        init_bus();
        start_condition();
        send_byte(8'hA1); // Read address
        send_ack();
        wait_settle();
        if (dut.state !== dut.data) 
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - not in data state");
        if (dut.bit_cnt !== 3'b111) 
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - bit counter not reloaded");
        
        // Test write after ACK
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        wait_settle();
        if (dut.state !== dut.get_mem_adr) 
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: write_after_ack - not in get_mem_adr state");
        if (dut.bit_cnt !== 3'b111) 
            $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: write_after_ack - bit counter not reloaded");
        
        $display("  Slave ACK state tests passed");
    endtask
    
    // Test: Memory address reception
    task automatic test_memory_address_reception();
        $display("Testing memory address reception [REQ_MEMORY_ADDRESS_RECEPTION]");
        
        // Test implemented memory address
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        send_byte(8'h05); // Valid memory address
        wait_settle();
        if (dut.mem_adr !== 8'h05) 
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - address not stored");
        if (dut.state !== dut.gma_ack) 
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - not in gma_ack state");
        check_sda_low("implemented_memory_address - SDA not low for ACK");
        
        // Test acknowledged out-of-range address (0-15 is valid, so test 16)
        init_bus();
        start_condition();
        send_byte(8'hA0);
        send_ack();
        send_byte(8'h10); // Address 16 (out of range)
        wait_settle();
        if (dut.mem_adr !== 8'h10) 
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: acknowledged_out_of_range_address - address not stored");
        if (dut.state !== dut.gma_ack) 
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: acknowledged_out_of_range_address - not in gma_ack state");
        check_sda_low("acknowledged_out_of_range_address - SDA not low for ACK");
        
        // Test rejected address (address > 15 should not be acknowledged)
        init_bus();
        start_condition();
        send_byte(8'hA0);
        send_ack();
        send_byte(8'h20); // Address 32 (out of range)
        wait_settle();
        if (dut.state === dut.gma_ack) 
            $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: rejected_address - should not be in gma_ack state");
        
        $display("  Memory address reception tests passed");
    endtask
    
    // Test: GMA ACK state
    task automatic test_gma_ack_state();
        $display("Testing GMA ACK state [REQ_GMA_ACK_STATE]");
        
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        send_byte(8'h03); // Memory address
        send_ack();
        wait_settle();
        if (dut.state !== dut.data) 
            $fatal(1, "FAIL [REQ_GMA_ACK_STATE]: gma_ack_active - not in data state");
        if (dut.bit_cnt !== 3'b111) 
            $fatal(1, "FAIL [REQ_GMA_ACK_STATE]: gma_ack_active - bit counter not reloaded");
        
        $display("  GMA ACK state test passed");
    endtask
    
    // Test: Write data storage
    task automatic test_write_data_storage();
        $display("Testing write data storage [REQ_WRITE_DATA_STORAGE]");
        
        // Test write data complete
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        send_byte(8'h02); // Memory address
        send_ack();
        send_byte(8'hCD); // Data
        wait_settle();
        if (dut.mem[2] !== 8'hCD) 
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - data not stored");
        if (dut.state !== dut.data_ack) 
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - not in data_ack state");
        if (dut.mem_adr !== 8'h03) 
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - memory address not incremented");
        
        // Test write data in progress (partial byte)
        init_bus();
        start_condition();
        send_byte(8'hA0);
        send_ack();
        send_byte(8'h04);
        send_ack();
        // Send only 4 bits
        send_bit(1'b1);
        send_bit(1'b0);
        send_bit(1'b1);
        send_bit(1'b0);
        wait_settle();
        if (dut.state !== dut.data) 
            $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_in_progress - should still be in data state");
        
        $display("  Write data storage tests passed");
    endtask
    
    // Test: Read data shift out
    task automatic test_read_data_shift_out();
        $display("Testing read data shift out [REQ_READ_DATA_SHIFT_OUT]");
        
        // Setup: Write data to memory
        init_bus();
        start_condition();
        send_byte(8'hA0);
        send_ack();
        send_byte(8'h00);
        send_ack();
        send_byte(8'h5A);
        send_ack();
        stop_condition();
        
        // Test read data shift
        init_bus();
        start_condition();
        send_byte(8'hA1); // Read address
        send_ack();
        // Read first bit
        bit bit_val;
        read_bit(bit_val);
        wait_settle();
        if (dut.mem_do[7] !== 1'b0) 
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - MSB not shifted out correctly");
        
        // Test read data complete valid
        init_bus();
        start_condition();
        send_byte(8'hA1);
        send_ack();
        // Read full byte
        for (int i = 0; i < 8; i++) begin
            read_bit(bit_val);
        end
        wait_settle();
        if (dut.state !== dut.data_ack) 
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - not in data_ack state");
        if (dut.mem_adr !== 8'h01) 
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - address not incremented");
        
        // Test read data complete invalid (address out of range)
        init_bus();
        start_condition();
        send_byte(8'hA0);
        send_ack();
        send_byte(8'h10); // Out of range address
        send_ack();
        stop_condition();
        
        init_bus();
        start_condition();
        send_byte(8'hA1);
        send_ack();
        // Read full byte
        for (int i = 0; i < 8; i++) begin
            read_bit(bit_val);
        end
        wait_settle();
        if (dut.state !== dut.data_ack) 
            $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_invalid - not in data_ack state");
        
        $display("  Read data shift out tests passed");
    endtask
    
    // Test: Data ACK state
    task automatic test_data_ack_state();
        $display("Testing data ACK state [REQ_DATA_ACK_STATE]");
        
        // Test read continue (master sends ACK)
        init_bus();
        start_condition();
        send_byte(8'hA1); // Read address
        send_ack();
        // Read data byte
        bit bit_val;
        for (int i = 0; i < 8; i++) begin
            read_bit(bit_val);
        end
        send_ack(); // Master ACK
        wait_settle();
        if (dut.state !== dut.data) 
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_continue - not in data state");
        
        // Test read stop (master sends NACK)
        init_bus();
        start_condition();
        send_byte(8'hA1);
        send_ack();
        for (int i = 0; i < 8; i++) begin
            read_bit(bit_val);
        end
        send_nack(); // Master NACK
        wait_settle();
        if (dut.state !== dut.idle) 
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_stop - not in idle state");
        
        // Test write continue
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        send_ack();
        send_byte(8'h00); // Memory address
        send_ack();
        send_byte(8'h11); // Data
        send_ack();
        wait_settle();
        if (dut.state !== dut.data) 
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: write_continue - not in data state");
        if (dut.bit_cnt !== 3'b111) 
            $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: write_continue - bit counter not reloaded");
        
        $display("  Data ACK state tests passed");
    endtask
    
    // Test: SDA output control
    task automatic test_sda_output_control();
        $display("Testing SDA output control [REQ_SDA_OUTPUT_CONTROL]");
        
        // Test SDA driven low
        init_bus();
        start_condition();
        send_byte(8'hA0); // Write address
        wait_settle();
        check_sda_low("sda_driven_low - SDA should be low during ACK");
        
        // Test SDA released
        init_bus();
        start_condition();
        send_byte(8'hB0); // Wrong address
        wait_settle();
        check_sda_released("sda_released - SDA should be released");
        
        $display("  SDA output control tests passed");
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting I2C slave model testbench");
        
        test_start_stop_detection();
        test_reset_on_start_stop();
        test_address_recognition();
        test_read_data_preload();
        test_slave_ack_state();
        test_memory_address_reception();
        test_gma_ack_state();
        test_write_data_storage();
        test_read_data_shift_out();
        test_data_ack_state();
        test_sda_output_control();
        
        $display("ALL TESTS PASSED");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: Testbench timeout");
    end

endmodule
