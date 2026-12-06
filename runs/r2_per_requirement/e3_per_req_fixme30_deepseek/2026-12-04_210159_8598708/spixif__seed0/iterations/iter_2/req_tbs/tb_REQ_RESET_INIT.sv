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
    
    // Task to check reset state with proper settle delay
    task check_reset_state;
        input [127:0] test_name;
        begin
            // Wait for outputs to settle after reset
            #1;
            
            // Check all outputs are in reset state
            if (FRE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset");
            if (FWE !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset");
            if (RD !== 8'h00) $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset");
            if (SS !== 1) $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset");
            if (SCK !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset");
            if (MOSI !== 0) $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset");
        end
    endtask
    
    // Task to apply reset synchronously
    task apply_reset;
        begin
            // Assert reset at negedge to avoid race with posedge sampling
            @(negedge Clk);
            Rst = 1;
            // Wait for reset to propagate through DUT (synchronous reset needs clock edge)
            repeat (2) @(posedge Clk);
            #1; // Settle delay
        end
    endtask
    
    // Task to release reset synchronously
    task release_reset;
        begin
            @(negedge Clk);
            Rst = 0;
            // Wait for reset release to propagate
            repeat (2) @(posedge Clk);
            #1; // Settle delay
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
        repeat (2) @(posedge Clk);
        
        // Test 1: Basic reset with default inputs
        apply_reset();
        check_reset_state("reset_active_basic");
        release_reset();
        check_reset_state("after_reset_release_basic");
        
        // Test 2: Reset with different input configurations
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        apply_reset();
        check_reset_state("reset_with_different_inputs");
        release_reset();
        check_reset_state("after_reset_release_diff_inputs");
        
        // Test 3: Reset during active operation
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
        apply_reset();
        check_reset_state("reset_during_operation");
        release_reset();
        check_reset_state("after_reset_during_operation");
        
        // Test 4: Multiple reset cycles
        apply_reset();
        check_reset_state("reset_cycle_1");
        release_reset();
        
        apply_reset();
        check_reset_state("reset_cycle_2");
        release_reset();
        
        // Test 5: Reset with all inputs at maximum values
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        apply_reset();
        check_reset_state("reset_max_inputs");
        release_reset();
        check_reset_state("after_reset_max_inputs");
        
        // Final check - apply reset one more time and verify
        apply_reset();
        check_reset_state("final_reset_check");
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
    // Monitor for unexpected behavior during reset
    // Check on negedge to avoid race with DUT's synchronous reset logic
    always @(negedge Clk) begin
        if (Rst) begin
            // Wait for outputs to settle after clock edge
            #1;
            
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
