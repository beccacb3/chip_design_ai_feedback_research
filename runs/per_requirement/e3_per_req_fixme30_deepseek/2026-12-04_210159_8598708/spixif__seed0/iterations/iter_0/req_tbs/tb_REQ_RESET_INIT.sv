`timescale 1ns/1ps

module tb_REQ_RESET_INIT;
    // DUT signals
    reg Rst;
    reg Clk;
    reg LSB;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg DAV;
    reg [8:0] TD;
    reg MISO;
    wire FRE;
    wire FWE;
    wire [7:0] RD;
    wire SS;
    wire SCK;
    wire MOSI;
    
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
            // Check all outputs are in reset state
            if (FRE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset");
            if (FWE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset");
            if (RD !== 8'h00) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset");
            if (SS !== 1) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset");
            if (SCK !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset");
            if (MOSI !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset");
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
        @(posedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_active");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release
        check_reset_state("after_reset_release");
        
        // Test with different configurations to ensure reset works regardless
        // Apply reset with different input values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        @(posedge Clk);
        Rst = 1;
        #20;
        
        // Check reset state with different inputs
        check_reset_state("reset_with_different_inputs");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release with different inputs
        check_reset_state("after_reset_release_diff_inputs");
        
        // Test reset during active operation
        // Start a transmission
        Rst = 0;
        LSB = 0;
        Mode = 2'b00;
        Rate = 3'b001;
        DAV = 1;
        TD = 9'h0AA;
        MISO = 0;
        
        // Wait for some clock cycles to start transmission
        repeat (5) @(posedge Clk);
        
        // Apply reset during operation
        Rst = 1;
        #20;
        
        // Check reset state
        check_reset_state("reset_during_operation");
        
        // Release reset
        @(posedge Clk);
        Rst = 0;
        #20;
        
        // Verify reset state maintained after release
        check_reset_state("after_reset_during_operation");
        
        // Final check - apply reset one more time and verify
        Rst = 1;
        #10;
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Rst) begin
            // During reset, outputs should be in reset state
            if (FRE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared during reset");
            if (FWE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared during reset");
            if (RD !== 8'h00) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared during reset");
            if (SS !== 1) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high during reset");
            if (SCK !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low during reset");
            if (MOSI !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low during reset");
        end
    end

endmodule
