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

// Clock generation
always #5 scl = ~scl;

// Testbench control
int error_count = 0;
logic [7:0] mem_model [0:15]; // Expected memory model

// Task: I2C start condition
task i2c_start();
    begin
        @(negedge scl);
        sda_drive = 1'b1;
        #1;
        sda_drive = 1'b0;  // Start condition: SDA falls while SCL high
        #1;
        sda_drive = 1'b1;  // Release SDA after start
        @(posedge scl);
        #1;
    end
endtask

// Task: I2C stop condition
task i2c_stop();
    begin
        @(negedge scl);
        sda_drive = 1'b0;
        #1;
        sda_drive = 1'b1;  // Stop condition: SDA rises while SCL high
        #1;
        @(posedge scl);
        #1;
        sda_drive = 1'b1;  // Release SDA after stop
    end
endtask

// Task: Send one byte (MSB first) and return ACK
task send_byte(input [7:0] data, output logic ack);
    int i;
    begin
        for (i = 7; i >= 0; i--) begin
            @(negedge scl);
            sda_drive = data[i];
            #1;
            @(posedge scl);
            #1;
        end
        // ACK bit
        @(negedge scl);
        sda_drive = 1'b1; // Release for slave ACK
        #1;
        @(posedge scl);
        #1;
        ack = ~sda; // Sample SDA (0 = ACK)
        @(negedge scl);
        #1;
    end
endtask

// Task: Read one byte from slave
task read_byte(output logic [7:0] data, input logic send_ack);
    int i;
    begin
        data = 8'h00;
        for (i = 7; i >= 0; i--) begin
            @(negedge scl);
            sda_drive = 1'b1; // Release for slave to drive
            #1;
            @(posedge scl);
            #1;
            data[i] = sda;
        end
        // ACK/NACK from master
        @(negedge scl);
        sda_drive = send_ack ? 1'b0 : 1'b1;
        #1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive = 1'b1;
        #1;
    end
endtask

// Task: Write transaction (address + mem_addr + data)
task i2c_write(input [6:0] addr, input [7:0] mem_addr, input [7:0] data, output logic ack_addr, output logic ack_mem, output logic ack_data);
    begin
        i2c_start();
        send_byte({addr, 1'b0}, ack_addr);
        send_byte(mem_addr, ack_mem);
        send_byte(data, ack_data);
        i2c_stop();
    end
endtask

// Task: Read transaction (address + mem_addr + read data)
task i2c_read(input [6:0] addr, input [7:0] mem_addr, output logic [7:0] data, output logic ack_addr, output logic ack_mem);
    logic ack;
    begin
        i2c_start();
        send_byte({addr, 1'b0}, ack_addr);
        send_byte(mem_addr, ack_mem);
        i2c_start(); // Repeated start
        send_byte({addr, 1'b1}, ack_addr);
        read_byte(data, 1'b0); // NACK last byte
        i2c_stop();
    end
endtask

// Test: Start/Stop detection [REQ_START_STOP_DETECTION]
task test_start_stop_detection();
    begin
        $display("Testing start/stop detection [REQ_START_STOP_DETECTION]");
        
        // Test start detection
        i2c_start();
        #10;
        // After start, FSM should be in idle, sda_o released
        if (dut.sta !== 1'b1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - sta not set");
        if (dut.sto !== 1'b0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - sto not cleared");
        if (dut.i2c_reset !== 1'b1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: start_detected - i2c_reset not asserted");
        
        // Test stop detection
        i2c_stop();
        #10;
        if (dut.sto !== 1'b1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - sto not set");
        if (dut.sta !== 1'b0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - sta not cleared");
        if (dut.i2c_reset !== 1'b1) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: stop_detected - i2c_reset not asserted");
        
        // Test low clock data zero (no start/stop)
        @(negedge scl);
        sda_drive = 1'b0;
        #1;
        @(posedge scl);
        #1;
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_zero - false detection");
        
        // Test low clock data one (no start/stop)
        @(negedge scl);
        sda_drive = 1'b1;
        #1;
        @(posedge scl);
        #1;
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) $fatal(1, "FAIL [REQ_START_STOP_DETECTION]: low_clock_data_one - false detection");
        
        $display("PASS: Start/stop detection [REQ_START_STOP_DETECTION]");
    end
endtask

// Test: Reset on start/stop [REQ_RESET_ON_START_STOP]
task test_reset_on_start_stop();
    logic ack;
    begin
        $display("Testing reset on start/stop [REQ_RESET_ON_START_STOP]");
        
        // Start a transaction, then reset with start
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        #5;
        i2c_start(); // New start
        #5;
        if (dut.state !== dut.idle) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - state not idle");
        if (dut.sda_o !== 1'b1) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - sda_o not released");
        if (dut.ld !== 1'b1) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: start_reset - ld not asserted");
        
        // Reset with stop
        i2c_stop();
        #5;
        if (dut.state !== dut.idle) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - state not idle");
        if (dut.sda_o !== 1'b1) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - sda_o not released");
        if (dut.ld !== 1'b1) $fatal(1, "FAIL [REQ_RESET_ON_START_STOP]: stop_reset - ld not asserted");
        
        $display("PASS: Reset on start/stop [REQ_RESET_ON_START_STOP]");
    end
endtask

// Test: Address recognition [REQ_ADDRESS_RECOGNITION]
task test_address_recognition();
    logic ack;
    begin
        $display("Testing address recognition [REQ_ADDRESS_RECOGNITION]");
        
        // Address match write
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - no ACK");
        if (dut.my_adr !== 1'b1) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - my_adr not set");
        if (dut.state !== dut.slave_ack) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - state not slave_ack");
        if (dut.rw !== 1'b0) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_write - rw not 0");
        i2c_stop();
        
        // Address match read
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - no ACK");
        if (dut.my_adr !== 1'b1) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - my_adr not set");
        if (dut.state !== dut.slave_ack) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - state not slave_ack");
        if (dut.rw !== 1'b1) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_match_read - rw not 1");
        i2c_stop();
        
        // Address mismatch
        i2c_start();
        send_byte({7'b001_0001, 1'b0}, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - ACK given for wrong address");
        if (dut.my_adr !== 1'b0) $fatal(1, "FAIL [REQ_ADDRESS_RECOGNITION]: address_mismatch - my_adr set for wrong address");
        i2c_stop();
        
        $display("PASS: Address recognition [REQ_ADDRESS_RECOGNITION]");
    end
endtask

// Test: Read data preload [REQ_READ_DATA_PRELOAD]
task test_read_data_preload();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing read data preload [REQ_READ_DATA_PRELOAD]");
        
        // Write data to memory first
        i2c_write(7'b001_0000, 8'h00, 8'hA5, ack, ack, ack);
        #5;
        
        // Read transaction
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        #5;
        if (dut.mem_do !== 8'hA5) $fatal(1, "FAIL [REQ_READ_DATA_PRELOAD]: read_preload - mem_do not preloaded with memory data");
        read_byte(data, 1'b0);
        if (data !== 8'hA5) $fatal(1, "FAIL [REQ_READ_DATA_PRELOAD]: read_preload - data mismatch");
        i2c_stop();
        
        $display("PASS: Read data preload [REQ_READ_DATA_PRELOAD]");
    end
endtask

// Test: Slave ACK state [REQ_SLAVE_ACK_STATE]
task test_slave_ack_state();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing slave ACK state [REQ_SLAVE_ACK_STATE]");
        
        // Write operation
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        #5;
        if (dut.state !== dut.get_mem_adr) $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: write_after_ack - state not get_mem_adr");
        if (dut.bit_cnt !== 3'b000) $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: write_after_ack - bit_cnt not reloaded");
        i2c_stop();
        
        // Read operation
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        #5;
        if (dut.state !== dut.data) $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - state not data");
        if (dut.bit_cnt !== 3'b000) $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - bit_cnt not reloaded");
        if (dut.sda_o !== dut.mem_do[7]) $fatal(1, "FAIL [REQ_SLAVE_ACK_STATE]: read_after_ack - MSB not driven on SDA");
        i2c_stop();
        
        $display("PASS: Slave ACK state [REQ_SLAVE_ACK_STATE]");
    end
endtask

// Test: Memory address reception [REQ_MEMORY_ADDRESS_RECEPTION]
task test_memory_address_reception();
    logic ack;
    begin
        $display("Testing memory address reception [REQ_MEMORY_ADDRESS_RECEPTION]");
        
        // Valid memory address (0-15)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h0A, ack);
        if (ack !== 1'b0) $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - no ACK for valid address");
        if (dut.mem_adr !== 8'h0A) $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - mem_adr not stored");
        if (dut.state !== dut.gma_ack) $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: implemented_memory_address - state not gma_ack");
        i2c_stop();
        
        // Out of range address (16-255) - should not ACK per spec
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h10, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: acknowledged_out_of_range_address - ACK given for out-of-range");
        i2c_stop();
        
        // Rejected address (spec says no ACK for out of range)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'hFF, ack);
        if (ack !== 1'b1) $fatal(1, "FAIL [REQ_MEMORY_ADDRESS_RECEPTION]: rejected_address - ACK given for rejected address");
        i2c_stop();
        
        $display("PASS: Memory address reception [REQ_MEMORY_ADDRESS_RECEPTION]");
    end
endtask

// Test: GMA ACK state [REQ_GMA_ACK_STATE]
task test_gma_ack_state();
    logic ack;
    begin
        $display("Testing GMA ACK state [REQ_GMA_ACK_STATE]");
        
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h05, ack);
        #5;
        if (dut.state !== dut.data) $fatal(1, "FAIL [REQ_GMA_ACK_STATE]: gma_ack_active - state not data");
        if (dut.bit_cnt !== 3'b000) $fatal(1, "FAIL [REQ_GMA_ACK_STATE]: gma_ack_active - bit_cnt not reloaded");
        i2c_stop();
        
        $display("PASS: GMA ACK state [REQ_GMA_ACK_STATE]");
    end
endtask

// Test: Write data storage [REQ_WRITE_DATA_STORAGE]
task test_write_data_storage();
    logic ack;
    logic [7:0] temp_data;
    int i;
    begin
        $display("Testing write data storage [REQ_WRITE_DATA_STORAGE]");
        
        // Write data to memory
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h03, ack);
        send_byte(8'h5A, ack);
        #5;
        if (dut.mem[3] !== 8'h5A) $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - memory not updated");
        if (dut.state !== dut.data_ack) $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - state not data_ack");
        if (dut.mem_adr !== 8'h04) $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_complete - mem_adr not incremented");
        i2c_stop();
        
        // Test write data in progress (partial byte)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h06, ack);
        // Send only 4 bits
        temp_data = 8'hC0;
        for (i = 7; i >= 4; i--) begin
            @(negedge scl);
            sda_drive = temp_data[i];
            #1;
            @(posedge scl);
            #1;
        end
        #5;
        if (dut.state !== dut.data) $fatal(1, "FAIL [REQ_WRITE_DATA_STORAGE]: write_data_in_progress - state changed before byte complete");
        // Complete the byte
        for (i = 3; i >= 0; i--) begin
            @(negedge scl);
            sda_drive = temp_data[i];
            #1;
            @(posedge scl);
            #1;
        end
        // ACK
        @(negedge scl);
        sda_drive = 1'b1;
        #1;
        @(posedge scl);
        #1;
        @(negedge scl);
        sda_drive = 1'b1;
        #1;
        i2c_stop();
        
        $display("PASS: Write data storage [REQ_WRITE_DATA_STORAGE]");
    end
endtask

// Test: Read data shift out [REQ_READ_DATA_SHIFT_OUT]
task test_read_data_shift_out();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing read data shift out [REQ_READ_DATA_SHIFT_OUT]");
        
        // Setup memory
        i2c_write(7'b001_0000, 8'h00, 8'h11, ack, ack, ack);
        i2c_write(7'b001_0000, 8'h01, 8'h22, ack, ack, ack);
        #5;
        
        // Read transaction
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        read_byte(data, 1'b1); // ACK to continue
        if (data !== 8'h11) $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - first byte mismatch");
        read_byte(data, 1'b0); // NACK to stop
        if (data !== 8'h22) $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_shift - second byte mismatch");
        i2c_stop();
        
        // Test read data complete valid
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        read_byte(data, 1'b1);
        #5;
        if (dut.state !== dut.data_ack) $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - state not data_ack");
        if (dut.mem_adr !== 8'h01) $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_valid - mem_adr not incremented");
        i2c_stop();
        
        // Test read data complete invalid (out of range)
        i2c_write(7'b001_0000, 8'h0F, 8'h33, ack, ack, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h0F, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        read_byte(data, 1'b1);
        #5;
        if (dut.mem_adr !== 8'h10) $fatal(1, "FAIL [REQ_READ_DATA_SHIFT_OUT]: read_data_complete_invalid - mem_adr not incremented past range");
        i2c_stop();
        
        $display("PASS: Read data shift out [REQ_READ_DATA_SHIFT_OUT]");
    end
endtask

// Test: Data ACK state [REQ_DATA_ACK_STATE]
task test_data_ack_state();
    logic ack;
    logic [7:0] data;
    begin
        $display("Testing data ACK state [REQ_DATA_ACK_STATE]");
        
        // Write continue
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        send_byte(8'hAA, ack);
        #5;
        if (dut.state !== dut.data) $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: write_continue - state not data after data_ack");
        if (dut.bit_cnt !== 3'b000) $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: write_continue - bit_cnt not reloaded");
        i2c_stop();
        
        // Read continue (master ACKs)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        read_byte(data, 1'b1); // ACK
        #5;
        if (dut.state !== dut.data) $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_continue - state not data after ACK");
        i2c_stop();
        
        // Read stop (master NACKs)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        send_byte(8'h00, ack);
        i2c_start();
        send_byte({7'b001_0000, 1'b1}, ack);
        read_byte(data, 1'b0); // NACK
        #5;
        if (dut.state !== dut.idle) $fatal(1, "FAIL [REQ_DATA_ACK_STATE]: read_stop - state not idle after NACK");
        i2c_stop();
        
        $display("PASS: Data ACK state [REQ_DATA_ACK_STATE]");
    end
endtask

// Test: SDA output control [REQ_SDA_OUTPUT_CONTROL]
task test_sda_output_control();
    logic ack;
    begin
        $display("Testing SDA output control [REQ_SDA_OUTPUT_CONTROL]");
        
        // SDA driven low (ACK)
        i2c_start();
        send_byte({7'b001_0000, 1'b0}, ack);
        #1;
        if (dut.sda_o !== 1'b0) $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_driven_low - sda_o not 0 during ACK");
        if (sda !== 1'b0) $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_driven_low - SDA not low");
        i2c_stop();
        
        // SDA released
        #5;
        if (dut.sda_o !== 1'b1) $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_released - sda_o not 1 after stop");
        if (sda !== 1'bz) $fatal(1, "FAIL [REQ_SDA_OUTPUT_CONTROL]: sda_released - SDA not high-impedance");
        
        $display("PASS: SDA output control [REQ_SDA_OUTPUT_CONTROL]");
    end
endtask

// Initial block to run all tests
initial begin
    int i;
    // Initialize memory model
    for (i = 0; i < 16; i++) mem_model[i] = 8'h00;
    
    // Wait for reset
    #10;
    
    // Run all tests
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
    
    // All tests passed
    $display("ALL TESTS PASSED");
    $finish;
end

// Timeout watchdog
initial begin
    #100000;
    $fatal(1, "FAIL: Testbench timeout");
end

endmodule
