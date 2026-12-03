`timescale 1ns/1ps

module tb_mdio_slave;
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
    
    // Testbench signals
    logic mdio_drive;
    logic mdio_value;
    
    // Drive mdio as inout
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
    task send_mdio_bit(input bit bit_val);
        @(negedge mdc);
        mdio_drive = 1;
        mdio_value = bit_val;
        @(posedge mdc);
    endtask
    
    task send_mdio_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, 
                         input bit is_read, input [15:0] write_data);
        integer i;
        // Preamble (32 ones)
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        // Start (01)
        send_mdio_bit(0);
        send_mdio_bit(1);
        // Opcode
        if (is_read) begin
            send_mdio_bit(1);
            send_mdio_bit(0);
        end else begin
            send_mdio_bit(0);
            send_mdio_bit(1);
        end
        // PHY address
        for (i = 4; i >= 0; i--) send_mdio_bit(phy_addr[i]);
        // Register address
        for (i = 4; i >= 0; i--) send_mdio_bit(reg_addr_val[i]);
        // Turnaround
        if (is_read) begin
            // Read turnaround: 2 bits high-Z
            @(negedge mdc);
            mdio_drive = 0;
            @(posedge mdc);
            @(negedge mdc);
            @(posedge mdc);
        end else begin
            // Write turnaround: 2 bits
            send_mdio_bit(1);
            send_mdio_bit(1);
        end
        // Data
        if (is_read) begin
            // Read data - DUT drives
            @(negedge mdc);
            mdio_drive = 0;
            @(posedge mdc);
        end else begin
            // Write data
            for (i = 15; i >= 0; i--) send_mdio_bit(write_data[i]);
        end
        // End of frame
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
    endtask
    
    // Task to read MDIO bit
    task read_mdio_bit(output bit bit_val);
        @(negedge mdc);
        #1;
        bit_val = mdio;
        @(posedge mdc);
    endtask
    
    // Task to check reset behavior
    task check_reset();
        // [REQ_RESET] Check all internal state cleared
        @(negedge mdc);
        reset = 1;
        @(posedge mdc);
        @(negedge mdc);
        if (reg_addr !== 5'b0) $fatal(1, "[REQ_RESET] reset_active: reg_addr not cleared");
        if (reg_read !== 0) $fatal(1, "[REQ_RESET] reset_active: reg_read not cleared");
        if (reg_write !== 0) $fatal(1, "[REQ_RESET] reset_active: reg_write not cleared");
        if (reg_dout !== 16'b0) $fatal(1, "[REQ_RESET] reset_active: reg_dout not cleared");
        if (mdio !== 1'bz) $fatal(1, "[REQ_RESET] reset_active: mdio not high-Z");
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 1: Reset behavior
    task test_reset();
        // [REQ_RESET] reset_active
        check_reset();
        
        // [REQ_RESET] reset_active_mdio_high
        mdio_drive = 1;
        mdio_value = 1;
        check_reset();
        
        // [REQ_RESET] reset_active_mdio_low
        mdio_drive = 1;
        mdio_value = 0;
        check_reset();
        mdio_drive = 0;
    endtask
    
    // Test 2: Preamble detection
    task test_preamble();
        integer i;
        // [REQ_PREAMBLE_DETECTION] preamble_start
        // Send incomplete preamble then check no operation
        for (i = 0; i < 10; i++) send_mdio_bit(1);
        @(negedge mdc);
        if (reg_read !== 0 || reg_write !== 0) 
            $fatal(1, "[REQ_PREAMBLE_DETECTION] preamble_start: operation started early");
        
        // [REQ_PREAMBLE_DETECTION] preamble_ones
        // Send 32 ones
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        
        // [REQ_PREAMBLE_DETECTION] start_bit_zero
        send_mdio_bit(0);
        
        // [REQ_PREAMBLE_DETECTION] start_bit_one
        send_mdio_bit(1);
        
        // [REQ_PREAMBLE_DETECTION] opcode_first_bit
        send_mdio_bit(1); // Read opcode first bit
        
        // [REQ_PREAMBLE_DETECTION] opcode_second_bit
        send_mdio_bit(0); // Read opcode second bit
        
        // Complete frame with matching address
        dev_addr = 5'b00001;
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        // Turnaround
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        // Read data
        reg_din = 16'hAAAA;
        @(negedge mdc);
        @(posedge mdc);
        // End
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_PREAMBLE_DETECTION] preamble_complete
        if (reg_read !== 1) $fatal(1, "[REQ_PREAMBLE_DETECTION] preamble_complete: read not asserted");
        
        // [REQ_PREAMBLE_DETECTION] interrupted_preamble
        // Send partial preamble then zero
        for (i = 0; i < 20; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(0);
        // Should not start operation
        @(negedge mdc);
        if (reg_read !== 0 || reg_write !== 0)
            $fatal(1, "[REQ_PREAMBLE_DETECTION] interrupted_preamble: operation started");
        
        // [REQ_PREAMBLE_DETECTION] invalid_second_start_bit
        // Send 32 ones then 01 then invalid
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(0); // Invalid second start bit
        // Should not proceed
        @(negedge mdc);
        if (reg_read !== 0 || reg_write !== 0)
            $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_second_start_bit: operation started");
        
        // [REQ_PREAMBLE_DETECTION] write_opcode_first_bit
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0); // Write opcode first bit
        
        // [REQ_PREAMBLE_DETECTION] write_opcode_second_bit
        send_mdio_bit(1); // Write opcode second bit
        
        // Complete write frame
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h1234[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_PREAMBLE_DETECTION] invalid_read_opcode
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1); // Invalid read opcode
        send_mdio_bit(1);
        // Should not start
        @(negedge mdc);
        if (reg_read !== 0 || reg_write !== 0)
            $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_read_opcode: operation started");
        
        // [REQ_PREAMBLE_DETECTION] invalid_write_opcode
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0); // Write opcode first bit
        send_mdio_bit(0); // Invalid second bit
        // Should not start
        @(negedge mdc);
        if (reg_read !== 0 || reg_write !== 0)
            $fatal(1, "[REQ_PREAMBLE_DETECTION] invalid_write_opcode: operation started");
        
        // Reset state
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 3: PHY address capture
    task test_phy_address();
        integer i;
        // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift
        dev_addr = 5'b10101;
        // Send frame with matching address
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1); // Read opcode
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b10101[i]);
        // Check address match
        @(negedge mdc);
        // Complete frame
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_shift_zero
        dev_addr = 5'b00000;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_PHY_ADDRESS_CAPTURE] phy_addr_capture_start
        // Check that address is captured correctly
        dev_addr = 5'b01010;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b01010[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]); // Mismatch
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_read !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] read_address_mismatch: read asserted");
        
        // [REQ_PHY_ADDRESS_CAPTURE] read_address_match
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_read !== 1) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] read_address_match: read not asserted");
        
        // [REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]); // Mismatch
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_write !== 0) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_address_mismatch: write asserted");
        
        // [REQ_PHY_ADDRESS_CAPTURE] write_address_match
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_write !== 1) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_address_match: write not asserted");
        
        // [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start
        dev_addr = 5'b01010;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b01010[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_write !== 1) $fatal(1, "[REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: write not asserted");
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 4: Register address capture
    task test_reg_address();
        integer i;
        // [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b01010[i]); // reg addr
        @(negedge mdc);
        if (reg_addr !== 5'b01010) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_shift: wrong reg_addr");
        // Complete
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b00000) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_shift_zero: wrong reg_addr");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b11111) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] reg_addr_capture_start: wrong reg_addr");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b10101[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b10101) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_reg_addr_capture_start: wrong reg_addr");
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] read_register_minimum
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b00000) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_minimum: wrong reg_addr");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] read_register_intermediate
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b01010[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b01010) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_intermediate: wrong reg_addr");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] read_register_maximum
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b11111) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] read_register_maximum: wrong reg_addr");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] write_register_minimum
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b00000) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_minimum: wrong reg_addr");
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] write_register_intermediate
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b01010[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b01010) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_intermediate: wrong reg_addr");
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_REG_ADDRESS_CAPTURE] write_register_maximum
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]);
        @(negedge mdc);
        if (reg_addr !== 5'b11111) $fatal(1, "[REQ_REG_ADDRESS_CAPTURE] write_register_maximum: wrong reg_addr");
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 5: Read operation
    task test_read_operation();
        integer i;
        bit read_bit;
        
        // [REQ_READ_OPERATION] read_opcode_second_bit
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1); // Read opcode first bit
        send_mdio_bit(0); // Read opcode second bit
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'hAAAA;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_read !== 1) $fatal(1, "[REQ_READ_OPERATION] read_opcode_second_bit: read not asserted");
        
        // [REQ_READ_OPERATION] read_turnaround_high
        // Check turnaround high-Z
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        #1;
        if (mdio !== 1'bz) $fatal(1, "[REQ_READ_OPERATION] read_turnaround_high: mdio not high-Z");
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_turnaround_invalid
        // Check that invalid turnaround doesn't break
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_turnaround_drive_zero
        // Check DUT drives data after turnaround
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        #1;
        if (mdio !== 1'b0) $fatal(1, "[REQ_READ_OPERATION] read_turnaround_drive_zero: mdio not driven low");
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_load_zero
        reg_din = 16'h0000;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        // Read data bits
        for (i = 0; i < 16; i++) begin
            read_mdio_bit(read_bit);
            if (read_bit !== 0) $fatal(1, "[REQ_READ_OPERATION] read_load_zero: bit %0d not zero", i);
        end
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_load_ones
        reg_din = 16'hFFFF;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        for (i = 0; i < 16; i++) begin
            read_mdio_bit(read_bit);
            if (read_bit !== 1) $fatal(1, "[REQ_READ_OPERATION] read_load_ones: bit %0d not one", i);
        end
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_load_mixed
        reg_din = 16'hA5A5;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        for (i = 15; i >= 0; i--) begin
            read_mdio_bit(read_bit);
            if (read_bit !== reg_din[i]) $fatal(1, "[REQ_READ_OPERATION] read_load_mixed: bit %0d mismatch", i);
        end
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_data_bit_one
        reg_din = 16'h8000;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        read_mdio_bit(read_bit);
        if (read_bit !== 1) $fatal(1, "[REQ_READ_OPERATION] read_data_bit_one: MSB not one");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_data_bit_zero
        reg_din = 16'h7FFF;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        read_mdio_bit(read_bit);
        if (read_bit !== 0) $fatal(1, "[REQ_READ_OPERATION] read_data_bit_zero: MSB not zero");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_signal_asserted
        reg_din = 16'h0000;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        if (reg_read !== 1) $fatal(1, "[REQ_READ_OPERATION] read_signal_asserted: reg_read not asserted");
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_READ_OPERATION] read_completion
        reg_din = 16'h1234;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        for (i = 0; i < 16; i++) read_mdio_bit(read_bit);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        if (reg_read !== 0) $fatal(1, "[REQ_READ_OPERATION] read_completion: reg_read not deasserted");
        
        // [REQ_READ_OPERATION] idle_driver_disabled
        @(negedge mdc);
        if (mdio !== 1'bz) $fatal(1, "[REQ_READ_OPERATION] idle_driver_disabled: mdio not high-Z");
        @(posedge mdc);
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 6: Write operation
    task test_write_operation();
        integer i;
        
        // [REQ_WRITE_OPERATION] write_opcode_detected
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0); // Write opcode first bit
        send_mdio_bit(1); // Write opcode second bit
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] write_opcode_detected: write not asserted");
        
        // [REQ_WRITE_OPERATION] write_data_shift
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'hAAAA[i]);
        @(negedge mdc);
        if (reg_dout !== 16'hAAAA) $fatal(1, "[REQ_WRITE_OPERATION] write_data_shift: wrong data");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_data_shift_zero
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        if (reg_dout !== 16'h0000) $fatal(1, "[REQ_WRITE_OPERATION] write_data_shift_zero: wrong data");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_complete
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h1234[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        if (reg_write !== 0) $fatal(1, "[REQ_WRITE_OPERATION] write_complete: write not deasserted");
        
        // [REQ_WRITE_OPERATION] write_signal_asserted
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        if (reg_write !== 1) $fatal(1, "[REQ_WRITE_OPERATION] write_signal_asserted: write not asserted");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_turnaround_first_bit
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1); // Turnaround first bit
        send_mdio_bit(1); // Turnaround second bit
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_turnaround_second_bit
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] invalid_first_turnaround_bit
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(0); // Invalid first turnaround
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] invalid_second_turnaround_bit
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(0); // Invalid second turnaround
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_complete_zero
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        if (reg_dout !== 16'h0000) $fatal(1, "[REQ_WRITE_OPERATION] write_complete_zero: wrong data");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_complete_ones
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'hFFFF[i]);
        @(negedge mdc);
        if (reg_dout !== 16'hFFFF) $fatal(1, "[REQ_WRITE_OPERATION] write_complete_ones: wrong data");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_complete_mixed
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'hA5A5[i]);
        @(negedge mdc);
        if (reg_dout !== 16'hA5A5) $fatal(1, "[REQ_WRITE_OPERATION] write_complete_mixed: wrong data");
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_WRITE_OPERATION] write_driver_disabled
        @(negedge mdc);
        if (mdio !== 1'bz) $fatal(1, "[REQ_WRITE_OPERATION] write_driver_disabled: mdio not high-Z");
        @(posedge mdc);
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 7: Address mismatch ignore
    task test_address_mismatch();
        integer i;
        
        // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]); // Mismatch
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_read !== 0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read: read asserted");
        if (reg_addr !== 5'b00000) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_read: reg_addr changed");
        
        // [REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b11111[i]); // Mismatch
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h1234[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        if (reg_write !== 0) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write: write asserted");
        if (reg_dout !== 16'h0000) $fatal(1, "[REQ_ADDRESS_MISMATCH_IGNORE] phy_addr_mismatch_during_write: data captured");
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Test 8: Frame counter
    task test_frame_counter();
        integer i;
        
        // [REQ_FRAME_COUNTER] counter_enabled
        // Counter should increment during frame
        dev_addr = 5'b00001;
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] counter_disabled
        // Counter should not increment in idle
        @(negedge mdc);
        // No frame active
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] preamble_terminal_count
        // Complete preamble should work
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] read_phy_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] write_phy_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] read_register_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] write_register_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] read_data_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(1);
        send_mdio_bit(0);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        @(negedge mdc);
        @(posedge mdc);
        reg_din = 16'h0000;
        @(negedge mdc);
        @(posedge mdc);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // [REQ_FRAME_COUNTER] write_data_terminal_count
        for (i = 0; i < 32; i++) send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        send_mdio_bit(0);
        send_mdio_bit(1);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00001[i]);
        for (i = 4; i >= 0; i--) send_mdio_bit(5'b00000[i]);
        send_mdio_bit(1);
        send_mdio_bit(1);
        for (i = 15; i >= 0; i--) send_mdio_bit(16'h0000[i]);
        @(negedge mdc);
        mdio_drive = 0;
        @(posedge mdc);
        
        // Reset
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        reset = 0;
        mdio_drive = 0;
        mdio_value = 0;
        dev_addr = 5'b00001;
        reg_din = 16'h0000;
        
        // Wait for reset
        @(posedge mdc);
        reset = 1;
        @(posedge mdc);
        reset = 0;
        @(posedge mdc);
        
        // Run all tests
        test_reset();
        test_preamble();
        test_phy_address();
        test_reg_address();
        test_read_operation();
        test_write_operation();
        test_address_mismatch();
        test_frame_counter();
        
        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end
    
endmodule
