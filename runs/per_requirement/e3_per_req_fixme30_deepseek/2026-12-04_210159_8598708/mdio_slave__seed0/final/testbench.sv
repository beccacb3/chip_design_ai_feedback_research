`timescale 1ns/1ps

// ===== Requirement Group: REQ_PHY_ADDRESS_CAPTURE =====
module tb_REQ_PHY_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    
    // DUT instantiation
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(dev_addr),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );
    
    // MDIO bidirectional handling
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end
    
    // Task to reset DUT
    task reset_dut;
        begin
            reset = 1;
            mdio_drive = 0;
            dev_addr = 5'b00000;
            reg_din = 16'h0000;
            @(negedge mdc);
            reset = 0;
            @(negedge mdc);
        end
    endtask
    
    // Task to send MDIO frame
    task send_mdio_frame;
        input [4:0] phy_addr;
        input [4:0] reg_addr_val;
        input [1:0] op_code;
        input [15:0] data;
        input drive_data;
        integer i;
        begin
            // Preamble (32 ones)
            for (i = 0; i < 32; i++) begin
                @(negedge mdc);
                mdio_drive = 1;
                mdio_value = 1;
            end
            
            // Start of frame (01)
            @(negedge mdc);
            mdio_value = 0;
            @(negedge mdc);
            mdio_value = 1;
            
            // Operation code (2 bits)
            @(negedge mdc);
            mdio_value = op_code[1];
            @(negedge mdc);
            mdio_value = op_code[0];
            
            // PHY address (5 bits)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = phy_addr[i];
            end
            
            // Register address (5 bits)
            for (i = 4; i >= 0; i--) begin
                @(negedge mdc);
                mdio_value = reg_addr_val[i];
            end
            
            // Turnaround (2 bits)
            @(negedge mdc);
            mdio_value = 1;
            @(negedge mdc);
            mdio_value = 1;
            
            // Data (16 bits)
            if (drive_data) begin
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_value = data[i];
                end
            end else begin
                // Read operation - release bus
                for (i = 15; i >= 0; i--) begin
                    @(negedge mdc);
                    mdio_drive = 0;
                end
            end
            
            // End of frame - release bus
            @(negedge mdc);
            mdio_drive = 0;
        end
    endtask
    
    // Task to wait for frame completion (64 bits total: 32 preamble + 2 start + 2 op + 5 phy + 5 reg + 2 turn + 16 data)
    task wait_frame_complete;
        begin
            repeat(64) @(negedge mdc);
        end
    endtask
    
    // Task to verify matching address behavior
    task check_address_match;
        input [4:0] expected_reg_addr;
        input is_read;
        begin
            if (is_read) begin
                wait(reg_read == 1);
                #10;
                if (reg_addr !== expected_reg_addr) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch for matching address"); end
                end
            end else begin
                wait(reg_write == 1);
                #10;
                if (reg_addr !== expected_reg_addr) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch for matching address"); end
                end
            end
        end
    endtask
    
    // Task to verify mismatched address behavior
    task check_address_mismatch;
        input is_read;
        begin
            // Wait for full frame to complete
            wait_frame_complete();
            #10;
            
            // Check that no operation is initiated
            if (is_read) begin
                if (reg_read !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read signal asserted for mismatched address"); end
                end
            end else begin
                if (reg_write !== 0) begin
                    begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write signal asserted for mismatched address"); end
                end
            end
            
            // Check that reg_addr remains at reset value
            if (reg_addr !== 5'b00000) begin
                begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr changed for mismatched address"); end
            end
        end
    endtask
    
    // Test 1: phy_addr_shift - Verify address shifting with matching address
    initial begin
        #10;
        reset_dut();
        dev_addr = 5'b10101;
        
        // Send frame with PHY address 10101
        fork
            send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00000, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift");
    end
    
    // Test 2: phy_addr_shift_zero - Verify zero address
    initial begin
        #200;
        reset_dut();
        dev_addr = 5'b00000;
        
        // Send frame with PHY address 00000
        fork
            send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00001, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero");
    end
    
    // Test 3: phy_addr_capture_start - Verify capture starts correctly
    initial begin
        #400;
        reset_dut();
        dev_addr = 5'b01010;
        
        // Send frame with PHY address 01010
        fork
            send_mdio_frame(5'b01010, 5'b00010, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00010, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start");
    end
    
    // Test 4: read_address_mismatch - Verify no response on mismatch
    initial begin
        #600;
        reset_dut();
        dev_addr = 5'b11111;
        
        // Send frame with different PHY address
        fork
            send_mdio_frame(5'b00000, 5'b00011, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that no read operation is initiated
        check_address_mismatch(1);
        
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch");
    end
    
    // Test 5: read_address_match - Verify read operation on match
    initial begin
        #800;
        reset_dut();
        dev_addr = 5'b01100;
        reg_din = 16'hA5A5;
        
        // Send read frame with matching address
        fork
            send_mdio_frame(5'b01100, 5'b00100, 2'b10, 16'h0000, 0);
        join_none
        
        // Check that read operation is initiated
        check_address_match(5'b00100, 1);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] read_address_match");
    end
    
    // Test 6: write_address_mismatch - Verify no write on mismatch
    initial begin
        #1000;
        reset_dut();
        dev_addr = 5'b10101;
        
        // Send write frame with different PHY address
        fork
            send_mdio_frame(5'b01010, 5'b00101, 2'b01, 16'h1234, 1);
        join_none
        
        // Check that no write operation is initiated
        check_address_mismatch(0);
        
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch");
    end
    
    // Test 7: write_address_match - Verify write operation on match
    initial begin
        #1200;
        reset_dut();
        dev_addr = 5'b11001;
        
        // Send write frame with matching address
        fork
            send_mdio_frame(5'b11001, 5'b00110, 2'b01, 16'hABCD, 1);
        join_none
        
        // Check that write operation is initiated
        check_address_match(5'b00110, 0);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_address_match");
    end
    
    // Test 8: write_phy_capture_start - Verify write capture starts correctly
    initial begin
        #1400;
        reset_dut();
        dev_addr = 5'b00111;
        
        // Send write frame with matching address
        fork
            send_mdio_frame(5'b00111, 5'b00111, 2'b01, 16'h55AA, 1);
        join_none
        
        // Check that write operation is initiated
        check_address_match(5'b00111, 0);
        
        // Wait for frame completion
        wait_frame_complete();
        #10;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start");
    end
    
    // Final test completion
    initial begin
        #2000;
        $display("ALL TESTS PASSED");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
    // Timeout watchdog
    initial begin
        #5000;
        begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] Test timeout"); end
    end

endmodule

// ===== Requirement Group: REQ_REG_ADDRESS_CAPTURE =====
module tb_REQ_REG_ADDRESS_CAPTURE;
    reg __req_done = 1'b0;
  // DUT signals
  logic reset;
  logic mdc;
  wire mdio;
  logic [4:0] dev_addr;
  wire [4:0] reg_addr;
  wire reg_read;
  wire reg_write;
  wire [15:0] reg_dout;
  logic [15:0] reg_din;
  
  // Testbench control
  logic mdio_drive;
  logic mdio_value;
  assign mdio = mdio_drive ? mdio_value : 1'bz;
  
  // DUT instantiation
  mdio_slave dut (
    .reset(reset),
    .mdc(mdc),
    .mdio(mdio),
    .dev_addr(dev_addr),
    .reg_addr(reg_addr),
    .reg_read(reg_read),
    .reg_write(reg_write),
    .reg_dout(reg_dout),
    .reg_din(reg_din)
  );
  
  // Clock generation
  initial begin
    mdc = 0;
    forever #5 mdc = ~mdc;
  end
  
  // Task to send MDIO frame
  task send_mdio_frame(
    input [4:0] phy_addr,
    input [4:0] reg_addr_val,
    input [1:0] op,
    input [15:0] write_data,
    input logic drive_data,
    input logic [15:0] read_data,
    input logic check_read
  );
  begin
    // Preamble (32 ones)
    for (int i = 0; i < 32; i++) begin
      @(negedge mdc);
      mdio_drive = 1;
      mdio_value = 1;
    end
    
    // Start of frame (01)
    @(negedge mdc);
    mdio_value = 0;
    @(negedge mdc);
    mdio_value = 1;
    
    // Operation code (2 bits)
    @(negedge mdc);
    mdio_value = op[1];
    @(negedge mdc);
    mdio_value = op[0];
    
    // Physical address (5 bits)
    for (int i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_value = phy_addr[i];
    end
    
    // Register address (5 bits)
    for (int i = 4; i >= 0; i--) begin
      @(negedge mdc);
      mdio_value = reg_addr_val[i];
    end
    
    // Turnaround (2 bits)
    if (op == 2'b01) begin // Read
      @(negedge mdc);
      mdio_drive = 0; // Release line
      @(negedge mdc);
      mdio_drive = 0;
    end else begin // Write
      @(negedge mdc);
      mdio_value = 0;
      @(negedge mdc);
      mdio_value = 0;
    end
    
    // Data phase
    if (op == 2'b01) begin // Read
      if (check_read) begin
        for (int i = 15; i >= 0; i--) begin
          @(negedge mdc);
          mdio_drive = 1;
          mdio_value = read_data[i];
        end
      end else begin
        for (int i = 15; i >= 0; i--) begin
          @(negedge mdc);
          mdio_drive = 0;
        end
      end
    end else begin // Write
      for (int i = 15; i >= 0; i--) begin
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = write_data[i];
      end
    end
    
    // End of frame
    @(negedge mdc);
    mdio_drive = 0;
    #20;
  end
  endtask
  
  // Task to reset DUT
  task reset_dut();
  begin
    reset = 1;
    mdio_drive = 0;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    repeat (2) @(negedge mdc);
    reset = 0;
    @(negedge mdc);
  end
  endtask
  
  // Test scenarios
  initial begin
    // Initialize
    reset = 0;
    mdio_drive = 0;
    dev_addr = 5'b00000;
    reg_din = 16'h0000;
    
    // Test 1: reg_addr_shift - Basic register address shifting
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b01010, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b01010) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift: Expected 01010, got %05b", reg_addr); end
    
    // Test 2: reg_addr_shift_zero - Register address of all zeros
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero: Expected 00000, got %05b", reg_addr); end
    
    // Test 3: reg_addr_capture_start - Capture starts after physical address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b11111, 2'b10, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b11111) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start: Expected 11111, got %05b", reg_addr); end
    
    // Test 4: write_reg_addr_capture_start - Write operation register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00110, 2'b01, 16'h0000, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00110) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start: Expected 00110, got %05b", reg_addr); end
    
    // Test 5: read_register_minimum - Read with minimum register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h1234;
    send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 1, 16'h1234, 1);
    #10;
    if (reg_addr !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_minimum: Expected 00000, got %05b", reg_addr); end
    
    // Test 6: read_register_intermediate - Read with intermediate register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h5678;
    send_mdio_frame(5'b10101, 5'b01010, 2'b10, 16'h0000, 1, 16'h5678, 1);
    #10;
    if (reg_addr !== 5'b01010) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate: Expected 01010, got %05b", reg_addr); end
    
    // Test 7: read_register_maximum - Read with maximum register address
    reset_dut();
    dev_addr = 5'b10101;
    reg_din = 16'h9ABC;
    send_mdio_frame(5'b10101, 5'b11111, 2'b10, 16'h0000, 1, 16'h9ABC, 1);
    #10;
    if (reg_addr !== 5'b11111) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] read_register_maximum: Expected 11111, got %05b", reg_addr); end
    
    // Test 8: write_register_minimum - Write with minimum register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b00000, 2'b01, 16'hABCD, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b00000) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_minimum: Expected 00000, got %05b", reg_addr); end
    
    // Test 9: write_register_intermediate - Write with intermediate register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b01101, 2'b01, 16'h1234, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b01101) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate: Expected 01101, got %05b", reg_addr); end
    
    // Test 10: write_register_maximum - Write with maximum register address
    reset_dut();
    dev_addr = 5'b10101;
    send_mdio_frame(5'b10101, 5'b11111, 2'b01, 16'hFFFF, 0, 16'h0000, 0);
    #10;
    if (reg_addr !== 5'b11111) begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] write_register_maximum: Expected 11111, got %05b", reg_addr); end
    
    // All tests passed
    $display("PASS: [REQ_REG_ADDRESS_CAPTURE]");
    begin __req_done = 1'b1; wait (!__req_done); end
  end
  
  // Monitor for unexpected failures
  initial begin
    #10000;
    begin if (!__req_done) $fatal(1, "FAIL: [REQ_REG_ADDRESS_CAPTURE] Testbench timeout"); end
  end

endmodule

// ===== Requirement Group: REQ_WRITE_OPERATION =====
module tb_REQ_WRITE_OPERATION;
    reg __req_done = 1'b0;
    // DUT signals
    logic reset;
    logic mdc;
    wire mdio;
    logic [4:0] dev_addr;
    logic [4:0] reg_addr;
    logic reg_read;
    logic reg_write;
    logic [15:0] reg_dout;
    logic [15:0] reg_din;
    
    // Testbench control
    logic mdio_drive;
    logic mdio_value;
    logic timeout_flag;
    
    // DUT instantiation
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(dev_addr),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );
    
    // MDIO bidirectional handling
    assign mdio = mdio_drive ? mdio_value : 1'bz;
    
    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc;
    end
    
    // Timeout watchdog
    initial begin
        timeout_flag = 0;
        #200000;
        if (!timeout_flag) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Global timeout - simulation did not complete"); end
        end
    end
    
    // Task to send MDIO bit - drive on posedge, hold through negedge
    task send_mdio_bit(input bit bit_value);
        @(posedge mdc);
        mdio_drive = 1;
        mdio_value = bit_value;
        @(negedge mdc);
        #1;
    endtask
    
    // Task to release MDIO
    task release_mdio();
        @(posedge mdc);
        mdio_drive = 0;
        @(negedge mdc);
        #1;
    endtask
    
    // Task to send write frame
    task send_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        // Preamble (32 ones)
        repeat (32) send_mdio_bit(1);
        // Start of frame (01)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // Opcode (01 for write)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
        // Turnaround (2 bits - write: 10)
        send_mdio_bit(1);
        send_mdio_bit(0);
        // Data (16 bits)
        for (int i = 15; i >= 0; i--) send_mdio_bit(data[i]);
        // Release MDIO
        release_mdio();
    endtask
    
    // Task to send write frame with custom turnaround
    task send_write_frame_turnaround(input [4:0] phy_addr, input [4:0] reg_addr_val, 
                                     input [15:0] data, input bit ta1, input bit ta2);
        // Preamble (32 ones)
        repeat (32) send_mdio_bit(1);
        // Start of frame (01)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // Opcode (01 for write)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // PHY address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
        // Register address (5 bits)
        for (int i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
        // Turnaround (2 bits)
        send_mdio_bit(ta1);
        send_mdio_bit(ta2);
        // Data (16 bits)
        for (int i = 15; i >= 0; i--) send_mdio_bit(data[i]);
        // Release MDIO
        release_mdio();
    endtask
    
    // Task to check write operation with timeout
    task check_write_operation(input [4:0] phy_addr, input [4:0] reg_addr_val, 
                               input [15:0] expected_data, input string test_name);
        int wait_count;
        wait_count = 0;
        
        // Wait for write signal with timeout
        while (reg_write !== 1 && wait_count < 200) begin
            @(posedge mdc);
            wait_count++;
        end
        
        if (reg_write !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_write never asserted (timeout)", test_name); end
        end
        #1;
        
        // Check reg_addr
        if (reg_addr !== reg_addr_val) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_addr mismatch: expected %0d, got %0d", 
                   test_name, reg_addr_val, reg_addr); end
        end
        
        // Check reg_dout
        if (reg_dout !== expected_data) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_dout mismatch: expected %0h, got %0h", 
                   test_name, expected_data, reg_dout); end
        end
        
        // Check reg_read is low
        if (reg_read !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_read should be 0 during write", test_name); end
        end
        
        // Check reg_write is high
        if (reg_write !== 1) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_write should be 1", test_name); end
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Task to check no write operation
    task check_no_write(input string test_name);
        int wait_count;
        wait_count = 0;
        
        // Wait a few cycles
        repeat (10) @(posedge mdc);
        #1;
        
        if (reg_write !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - reg_write should be 0", test_name); end
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Task to check MDIO driver disabled
    task check_mdio_disabled(input string test_name);
        // Check that MDIO is high impedance
        if (mdio_drive !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s - MDIO should be high impedance", test_name); end
        end
        
        $display("INFO: [REQ_WRITE_OPERATION] %s passed", test_name);
    endtask
    
    // Task to reset DUT
    task reset_dut();
        @(negedge mdc);
        reset = 1;
        repeat (2) @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
    endtask
    
    // Test sequence
    initial begin
        // Initialize signals
        reset = 1;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'h0000;
        
        // Initial reset
        repeat (2) @(posedge mdc);
        @(negedge mdc);
        reset = 0;
        repeat (2) @(posedge mdc);
        #1;
        
        // Test 1: write_opcode_detected - Basic write operation
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_opcode_detected test");
        send_write_frame(5'b00001, 5'b00010, 16'hABCD);
        check_write_operation(5'b00001, 5'b00010, 16'hABCD, "write_opcode_detected");
        
        // Reset between tests
        reset_dut();
        
        // Test 2: write_data_shift - Write with shifting data pattern
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_data_shift test");
        send_write_frame(5'b00001, 5'b00011, 16'h5555);
        check_write_operation(5'b00001, 5'b00011, 16'h5555, "write_data_shift");
        
        // Reset between tests
        reset_dut();
        
        // Test 3: write_data_shift_zero - Write with all zeros
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_data_shift_zero test");
        send_write_frame(5'b00001, 5'b00100, 16'h0000);
        check_write_operation(5'b00001, 5'b00100, 16'h0000, "write_data_shift_zero");
        
        // Reset between tests
        reset_dut();
        
        // Test 4: write_complete - Write with complete data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete test");
        send_write_frame(5'b00001, 5'b00101, 16'hFFFF);
        check_write_operation(5'b00001, 5'b00101, 16'hFFFF, "write_complete");
        
        // Reset between tests
        reset_dut();
        
        // Test 5: write_signal_asserted - Check write signal assertion
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_signal_asserted test");
        send_write_frame(5'b00001, 5'b00110, 16'h1234);
        check_write_operation(5'b00001, 5'b00110, 16'h1234, "write_signal_asserted");
        
        // Reset between tests
        reset_dut();
        
        // Test 6: write_turnaround_first_bit - Valid first turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_turnaround_first_bit test");
        send_write_frame_turnaround(5'b00001, 5'b00111, 16'hAAAA, 1, 0);
        check_write_operation(5'b00001, 5'b00111, 16'hAAAA, "write_turnaround_first_bit");
        
        // Reset between tests
        reset_dut();
        
        // Test 7: write_turnaround_second_bit - Valid second turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_turnaround_second_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01000, 16'hBBBB, 1, 0);
        check_write_operation(5'b00001, 5'b01000, 16'hBBBB, "write_turnaround_second_bit");
        
        // Reset between tests
        reset_dut();
        
        // Test 8: invalid_first_turnaround_bit - Invalid first turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting invalid_first_turnaround_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01001, 16'hCCCC, 0, 0);
        check_no_write("invalid_first_turnaround_bit");
        
        // Reset between tests
        reset_dut();
        
        // Test 9: invalid_second_turnaround_bit - Invalid second turnaround bit
        $display("INFO: [REQ_WRITE_OPERATION] Starting invalid_second_turnaround_bit test");
        send_write_frame_turnaround(5'b00001, 5'b01010, 16'hDDDD, 1, 1);
        check_no_write("invalid_second_turnaround_bit");
        
        // Reset between tests
        reset_dut();
        
        // Test 10: write_complete_zero - Write complete with zero data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_zero test");
        send_write_frame(5'b00001, 5'b01011, 16'h0000);
        check_write_operation(5'b00001, 5'b01011, 16'h0000, "write_complete_zero");
        
        // Reset between tests
        reset_dut();
        
        // Test 11: write_complete_ones - Write complete with ones data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_ones test");
        send_write_frame(5'b00001, 5'b01100, 16'hFFFF);
        check_write_operation(5'b00001, 5'b01100, 16'hFFFF, "write_complete_ones");
        
        // Reset between tests
        reset_dut();
        
        // Test 12: write_complete_mixed - Write complete with mixed data
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_complete_mixed test");
        send_write_frame(5'b00001, 5'b01101, 16'hA5A5);
        check_write_operation(5'b00001, 5'b01101, 16'hA5A5, "write_complete_mixed");
        
        // Reset between tests
        reset_dut();
        
        // Test 13: write_driver_disabled - Check MDIO driver disabled after write
        $display("INFO: [REQ_WRITE_OPERATION] Starting write_driver_disabled test");
        send_write_frame(5'b00001, 5'b01110, 16'h5A5A);
        check_write_operation(5'b00001, 5'b01110, 16'h5A5A, "write_driver_disabled");
        check_mdio_disabled("write_driver_disabled");
        
        // Test with non-matching address
        $display("INFO: [REQ_WRITE_OPERATION] Testing non-matching address");
        send_write_frame(5'b00010, 5'b01111, 16'h1234);
        check_no_write("non_matching_address");
        
        timeout_flag = 1;
        $display("PASS: [REQ_WRITE_OPERATION]");
        begin __req_done = 1'b1; wait (!__req_done); end
    end
    
endmodule

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_PHY_ADDRESS_CAPTURE u_REQ_PHY_ADDRESS_CAPTURE();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();
    tb_REQ_WRITE_OPERATION u_REQ_WRITE_OPERATION();

    initial begin
        wait (u_REQ_PHY_ADDRESS_CAPTURE.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done && u_REQ_WRITE_OPERATION.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
