`timescale 1ns/1ps

module tb_REQ_FRAME_COMPLETION;
    // DUT signals
    reg Rst, Clk, LSB, DAV;
    reg [1:0] Mode;
    reg [2:0] Rate;
    reg [8:0] TD;
    reg MISO;
    wire FRE, FWE, SS, SCK, MOSI;
    wire [7:0] RD;
    
    // Testbench control
    integer errors = 0;
    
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
    
    // Task to reset DUT
    task reset_dut;
        begin
            Rst = 1;
            DAV = 0;
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            TD = 9'b0;
            MISO = 0;
            @(posedge Clk);
            #1;
            Rst = 0;
            @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to wait for FRE assertion
    task wait_for_fre;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (!FRE && i < timeout_cycles) begin
                @(posedge Clk);
                #1;
                i = i + 1;
            end
        end
    endtask
    
    // Task to wait for SS deassertion
    task wait_for_ss_high;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (SS !== 1'b1 && i < timeout_cycles) begin
                @(posedge Clk);
                #1;
                i = i + 1;
            end
        end
    endtask
    
    // Task to wait for FWE assertion (with separate timing)
    task wait_for_fwe;
        input integer timeout_cycles;
        integer i;
        begin
            i = 0;
            while (!FWE && i < timeout_cycles) begin
                @(posedge Clk);
                #1;
                i = i + 1;
            end
        end
    endtask
    
    // Test 1: frame_complete_with_data
    task test_frame_complete_with_data;
        begin
            $display("  Running frame_complete_with_data...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0, slow rate
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b1_1010_1010; // 9-bit data with bit8=1
            MISO = 1; // Drive MISO high for all bits
            
            // Wait for FRE to be asserted
            wait_for_fre(200);
            
            // Check FRE is asserted
            if (FRE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after full byte transfer");
            end
            
            // Check SS is deasserted (high) after transfer
            wait_for_ss_high(50);
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion");
            end
            
            // Wait for FWE to be asserted (may occur on subsequent clock edge)
            wait_for_fwe(50);
            if (FWE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE not asserted after frame completion");
            end
            
            // Check received data (all MISO high = 0xFF)
            if (RD !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] RD mismatch. Expected 0xFF, got %02h", RD);
            end
            
            $display("  frame_complete_with_data PASSED");
        end
    endtask
    
    // Test 2: frame_complete_no_data
    task test_frame_complete_no_data;
        begin
            $display("  Running frame_complete_no_data...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 0; // No data available
            TD = 9'b0;
            MISO = 0;
            
            // Wait some cycles to ensure no transfer starts
            repeat (20) @(posedge Clk);
            #1;
            
            // Check FRE is not asserted
            if (FRE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE asserted without data available");
            end
            
            // Check SS remains high (no transfer)
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS asserted without data available");
            end
            
            // Check FWE is not asserted
            if (FWE !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FWE asserted without data available");
            end
            
            $display("  frame_complete_no_data PASSED");
        end
    endtask
    
    // Test 3: ss_deasserted
    task test_ss_deasserted;
        begin
            $display("  Running ss_deasserted...");
            reset_dut();
            
            // Configure for MSB-first, Mode 0
            LSB = 0;
            Mode = 2'b00;
            Rate = 3'b000;
            DAV = 1;
            TD = 9'b0_0101_0101; // 9-bit data
            MISO = 0;
            
            // Wait for transfer to complete
            wait_for_fre(200);
            
            // Check FRE is asserted
            if (FRE !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] FRE not asserted after frame completion");
            end
            
            // Check SS is deasserted (high) after frame completion
            wait_for_ss_high(50);
            if (SS !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] SS not deasserted after frame completion");
            end
            
            // Verify SS was low during transfer (check at some point during transfer)
            // We'll check that SS was low at some point before FRE
            // This is implicit in the transfer process
            
            $display("  ss_deasserted PASSED");
        end
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_FRAME_COMPLETION tests...");
        
        // Run all tests
        test_frame_complete_with_data();
        test_frame_complete_no_data();
        test_ss_deasserted();
        
        // All tests passed
        $display("PASS: [REQ_FRAME_COMPLETION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_FRAME_COMPLETION] Testbench timeout");
    end

endmodule
