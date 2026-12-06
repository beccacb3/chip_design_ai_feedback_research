module tb_REQ_RESET_INIT;
    // DUT signals
    logic Rst, Clk, LSB, DAV, MISO;
    logic [1:0] Mode;
    logic [2:0] Rate;
    logic [8:0] TD;
    logic FRE, FWE, SS, SCK, MOSI;
    logic [7:0] RD;
    
    // Clock generation
    logic clk_tb;
    initial begin
        clk_tb = 0;
        forever #5 clk_tb = ~clk_tb;
    end
    assign Clk = clk_tb;
    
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
        input string check_name;
        begin
            // Check all outputs are in reset state
            if (FRE !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset (got %0d)", FRE);
            end
            if (FWE !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset (got %0d)", FWE);
            end
            if (RD !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset (got %0h)", RD);
            end
            if (SS !== 1) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset (got %0d)", SS);
            end
            if (SCK !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset (got %0d)", SCK);
            end
            if (MOSI !== 0) begin
                $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset (got %0d)", MOSI);
            end
            $display("PASS: %s", check_name);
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
        
        // Wait for clock to start
        @(posedge Clk);
        @(negedge Clk);
        
        // Test 1: Assert reset and wait for clock edges to propagate
        Rst = 1;
        @(posedge Clk);
        @(negedge Clk);
        @(posedge Clk);
        @(negedge Clk);
        
        // Check reset state after reset has propagated through clock edges
        check_reset_state("reset_active");
        
        // Test 2: Keep reset asserted and change inputs
        // This verifies reset overrides any input changes
        LSB = 1;
        Mode = 2'b11;
        Rate = 3'b111;
        DAV = 1;
        TD = 9'h1FF;
        MISO = 1;
        
        // Wait for multiple clock edges to ensure reset dominates
        repeat (4) @(posedge Clk);
        @(negedge Clk);
        
        // Check outputs still in reset state
        check_reset_state("reset_active_with_stimulus");
        
        // Test 3: Release reset and verify outputs remain in reset state
        // until DAV triggers operation
        Rst = 0;
        @(posedge Clk);
        @(negedge Clk);
        
        // After reset release, outputs should remain in reset state
        if (FRE !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FRE not cleared after reset release (got %0d)", FRE);
        end
        if (FWE !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] FWE not cleared after reset release (got %0d)", FWE);
        end
        if (SS !== 1) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SS not high after reset release (got %0d)", SS);
        end
        if (SCK !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] SCK not low after reset release (got %0d)", SCK);
        end
        if (MOSI !== 0) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] MOSI not low after reset release (got %0d)", MOSI);
        end
        if (RD !== 8'h00) begin
            $fatal(1, "FAIL: [REQ_RESET_INIT] RD not cleared after reset release (got %0h)", RD);
        end
        
        $display("PASS: [REQ_RESET_INIT]");
        $finish;
    end
    
endmodule
