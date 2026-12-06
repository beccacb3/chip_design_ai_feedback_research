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
            
            // End of frame
            @(negedge mdc);
            mdio_drive = 0;
        end
    endtask
    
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
    
    // Test 1: phy_addr_shift - Verify address shifting
    initial begin
        integer i;
        logic [4:0] expected_phy;
        
        reset_dut();
        dev_addr = 5'b10101;
        
        // Send frame with PHY address 10101
        fork
            send_mdio_frame(5'b10101, 5'b00000, 2'b10, 16'h0000, 1);
        join_none
        
        // Monitor internal phy_add register
        // Since we can't access internal signals, verify through behavior
        // Check that read operation is initiated for matching address
        wait(reg_read == 1);
        #10;
        
        // Verify reg_addr is correct
        if (reg_addr !== 5'b00000) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift - reg_addr mismatch"); end
        end
        
        // Wait for frame completion
        #100;
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift");
    end
    
    // Test 2: phy_addr_shift_zero - Verify zero address
    initial begin
        integer i;
        
        #200;
        reset_dut();
        dev_addr = 5'b00000;
        
        // Send frame with PHY address 00000
        fork
            send_mdio_frame(5'b00000, 5'b00001, 2'b10, 16'h0000, 1);
        join_none
        
        // Check that read operation is initiated
        wait(reg_read == 1);
        #10;
        
        if (reg_addr !== 5'b00001) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero - reg_addr mismatch"); end
        end
        
        #100;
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
        wait(reg_read == 1);
        #10;
        
        if (reg_addr !== 5'b00010) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start - reg_addr mismatch"); end
        end
        
        #100;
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
        
        // Wait and check that no read operation is initiated
        #200;
        if (reg_read !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch - read signal asserted for mismatched address"); end
        end
        
        #100;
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
        wait(reg_read == 1);
        #10;
        
        if (reg_addr !== 5'b00100) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read_address_match - reg_addr mismatch"); end
        end
        
        #200;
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
        
        // Wait and check that no write operation is initiated
        #200;
        if (reg_write !== 0) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch - write signal asserted for mismatched address"); end
        end
        
        #100;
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
        wait(reg_write == 1);
        #10;
        
        if (reg_addr !== 5'b00110) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_address_match - reg_addr mismatch"); end
        end
        
        #200;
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
        wait(reg_write == 1);
        #10;
        
        if (reg_addr !== 5'b00111) begin
            begin if (!__req_done) $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start - reg_addr mismatch"); end
        end
        
        #200;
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

// ===== Combined Top-Level Runner =====
module mdio_slave_combined_tb;
    tb_REQ_PHY_ADDRESS_CAPTURE u_REQ_PHY_ADDRESS_CAPTURE();
    tb_REQ_REG_ADDRESS_CAPTURE u_REQ_REG_ADDRESS_CAPTURE();

    initial begin
        wait (u_REQ_PHY_ADDRESS_CAPTURE.__req_done && u_REQ_REG_ADDRESS_CAPTURE.__req_done);
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
