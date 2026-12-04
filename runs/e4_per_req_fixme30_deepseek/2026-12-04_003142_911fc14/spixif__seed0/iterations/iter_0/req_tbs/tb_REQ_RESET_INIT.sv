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
    
    // Test task to check reset state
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
        
        // Apply reset
        @(negedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Release reset
        @(negedge Clk);
        Rst = 0;
        #10;
        
        // Verify reset state maintained after release
        check_reset_state("post_reset_release");
        
        // Test with different configurations to ensure reset works
        // Set non-default values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        // Apply reset again
        @(negedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state with non-default inputs
        check_reset_state("reset_with_nondefault_inputs");
        
        // Release reset
        @(negedge Clk);
        Rst = 0;
        #10;
        
        // Final check after all resets
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Rst) begin
            // During reset, outputs should be stable
            if (FRE !== 0 || FWE !== 0 || SS !== 1 || SCK !== 0 || MOSI !== 0 || RD !== 8'h00)
                $fatal(1, "FAIL: [REQ_RESET_INIT] Output changed during reset");
        end
    end
    
endmodule
