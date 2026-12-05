`timescale 1ns/1ps

module tb_REQ_RESET_INIT;
    // DUT signals
    reg Rst, Clk, LSB, DAV, MISO;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Clock generation
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // DUT instantiation
    SPIxIF dut (
        .Rst(Rst),
        .Clk(Clk),
        .LSB(LSB),
        .Mode(Mode),
        .Rate(Rate),
        .DAV(DAV),
        .FRE(FRE),
        .TD(TD),
        .FWE(FWE),
        .RD(RD),
        .SS(SS),
        .SCK(SCK),
        .MOSI(MOSI),
        .MISO(MISO)
    );
    
    // Task to check reset state
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Check all outputs are at reset values
            if (FRE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset");
            if (FWE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset");
            if (SS !== 1) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset");
            if (SCK !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset");
            if (MOSI !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset");
            if (RD !== 8'h00) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not zero after reset");
        end
    endtask
    
    // Task to apply reset and check
    task apply_reset_and_check;
        input [127:0] test_name;
        begin
            // Apply reset on negative edge
            @(negedge Clk);
            Rst = 1;
            
            // Wait for reset to propagate (2 clock cycles)
            repeat (2) @(negedge Clk);
            
            // Check reset state
            check_reset_state(test_name);
            
            // Release reset on negative edge
            @(negedge Clk);
            Rst = 0;
            
            // Wait for reset release to settle
            repeat (2) @(negedge Clk);
            
            // Verify reset state maintained after release
            check_reset_state(test_name);
        end
    endtask
    
    // Test procedure
    initial begin
        // Initialize inputs
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b000;
        DAV = 0;
        TD = 9'h000;
        MISO = 0;
        
        // Wait for initial clock stabilization
        repeat (2) @(negedge Clk);
        
        // Test 1: Reset with default inputs
        apply_reset_and_check("reset_default");
        
        // Test 2: Set non-default values and reset
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply reset with non-default inputs
        apply_reset_and_check("reset_nondefault");
        
        // Test 3: Reset with mixed values
        LSB = 0;
        Mode = 2'b10;
        Rate = 3'b101;
        DAV = 0;
        TD = 9'h0AA;
        MISO = 0;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply reset with mixed inputs
        apply_reset_and_check("reset_mixed");
        
        // Final check with all inputs at non-default values
        LSB = 1;
        Mode = 2'b01;
        Rate = 3'b110;
        DAV = 1;
        TD = 9'h155;
        MISO = 1;
        
        // Wait for inputs to settle
        repeat (2) @(negedge Clk);
        
        // Apply final reset
        apply_reset_and_check("reset_final");
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
endmodule
