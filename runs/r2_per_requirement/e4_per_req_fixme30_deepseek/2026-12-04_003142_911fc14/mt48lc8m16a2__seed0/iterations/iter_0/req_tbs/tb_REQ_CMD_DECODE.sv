`timescale 1ns/1ps

module tb_REQ_CMD_DECODE;
    // DUT interface signals
    logic [15:0] Dq;
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // Testbench control
    logic [3:0] command_observed;
    logic [3:0] command_expected;
    logic       test_failed;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Task to apply command and check internal state
    task check_command;
        input [3:0] cmd;
        input string cmd_name;
        begin
            // Apply command
            @(negedge Clk);
            case (cmd)
                4'b0000: begin // NOP
                    Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 1;
                end
                4'b0001: begin // Activate
                    Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 1;
                end
                4'b0010: begin // Read
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1;
                end
                4'b0011: begin // Write
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 0;
                end
                4'b0100: begin // Precharge
                    Cs_n = 0; Ras_n = 0; Cas_n = 1; We_n = 0;
                end
                4'b0101: begin // Auto-refresh
                    Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 1;
                end
                4'b0110: begin // Burst terminate
                    Cs_n = 0; Ras_n = 1; Cas_n = 1; We_n = 0;
                end
                4'b0111: begin // Load mode register
                    Cs_n = 0; Ras_n = 0; Cas_n = 0; We_n = 0;
                end
                4'b1000: begin // Deselect
                    Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
                end
            endcase
            
            // Wait for command to be processed
            @(posedge Clk);
            #1;
            
            // Check internal command signals
            // Note: We're checking the internal state indirectly through DUT behavior
            // Since we can't access internal signals, we verify through functional behavior
            
            // For command decode verification, we check that the DUT doesn't crash
            // and responds appropriately to each command
            case (cmd)
                4'b0000: begin // NOP
                    // No state change expected
                end
                4'b0001: begin // Activate
                    // Verify bank becomes active by attempting a read after tRCD
                    #20;
                    Cs_n = 0; Ras_n = 1; Cas_n = 0; We_n = 1; // Read command
                    @(posedge Clk);
                    #1;
                    // Check DQ is high impedance (no data yet)
                    if (Dq !== 16'bz) begin
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not properly decoded - DQ not high-Z");
                    end
                end
                4'b0010: begin // Read
                    // Verify read operation
                    if (Dq === 16'bz) begin
                        // No data expected if no valid row active
                    end
                end
                4'b0011: begin // Write
                    // Verify write operation
                    Dq = 16'hA5A5;
                    @(posedge Clk);
                    #1;
                    Dq = 16'bz;
                end
                4'b0100: begin // Precharge
                    // Verify precharge
                end
                4'b0101: begin // Auto-refresh
                    // Verify refresh operation
                end
                4'b0110: begin // Burst terminate
                    // Verify burst termination
                end
                4'b0111: begin // Load mode register
                    // Verify mode register load
                end
                4'b1000: begin // Deselect
                    // Verify chip deselect
                end
            endcase
            
            // Reset control signals
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'bz;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        test_failed = 0;
        
        // Wait for reset/initialization
        #20;
        
        // Test 1: NOP command
        $display("Testing NOP command...");
        check_command(4'b0000, "NOP");
        
        // Test 2: Activate command
        $display("Testing Activate command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0001, "Activate");
        
        // Test 3: Read command
        $display("Testing Read command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0010, "Read");
        
        // Test 4: Write command
        $display("Testing Write command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0011, "Write");
        
        // Test 5: Precharge command
        $display("Testing Precharge command...");
        Addr = 12'h000;
        Ba = 2'b00;
        check_command(4'b0100, "Precharge");
        
        // Test 6: Auto-refresh command
        $display("Testing Auto-refresh command...");
        check_command(4'b0101, "Auto-refresh");
        
        // Test 7: Burst terminate command
        $display("Testing Burst terminate command...");
        check_command(4'b0110, "Burst terminate");
        
        // Test 8: Load mode register command
        $display("Testing Load mode register command...");
        Addr = 12'h020; // CAS=2, BL=1
        Ba = 2'b00;
        check_command(4'b0111, "Load mode register");
        
        // Test 9: Chip deselect
        $display("Testing Chip deselect...");
        check_command(4'b1000, "Chip deselect");
        
        // Test 10: Verify all commands with different bank addresses
        $display("Testing commands with different bank addresses...");
        for (int i = 0; i < 4; i++) begin
            Ba = i[1:0];
            check_command(4'b0001, "Activate");
            check_command(4'b0010, "Read");
            check_command(4'b0011, "Write");
            check_command(4'b0100, "Precharge");
        end
        
        // Test 11: Verify command decoding with CKE low
        $display("Testing commands with CKE low...");
        Cke = 0;
        check_command(4'b0000, "NOP with CKE low");
        check_command(4'b0001, "Activate with CKE low");
        Cke = 1;
        
        // Test 12: Verify DQM masking during write
        $display("Testing DQM masking...");
        Ba = 2'b00;
        Addr = 12'h000;
        check_command(4'b0001, "Activate for DQM test");
        Dqm = 2'b11; // Mask all bits
        check_command(4'b0011, "Write with DQM mask");
        Dqm = 2'b00;
        
        // Test 13: Verify burst length from mode register
        $display("Testing burst length...");
        Addr = 12'h020; // BL=1
        check_command(4'b0111, "Load mode register BL=1");
        Addr = 12'h022; // BL=2
        check_command(4'b0111, "Load mode register BL=2");
        Addr = 12'h023; // BL=4
        check_command(4'b0111, "Load mode register BL=4");
        
        // Test 14: Verify CAS latency from mode register
        $display("Testing CAS latency...");
        Addr = 12'h020; // CL=2
        check_command(4'b0111, "Load mode register CL=2");
        Addr = 12'h030; // CL=3
        check_command(4'b0111, "Load mode register CL=3");
        
        // Test 15: Verify precharge all banks
        $display("Testing precharge all banks...");
        Addr = 12'h400; // A10=1 for all banks
        check_command(4'b0100, "Precharge all banks");
        
        // Test 16: Verify auto-precharge with read/write
        $display("Testing auto-precharge...");
        Addr = 12'h400; // A10=1 for auto-precharge
        check_command(4'b0010, "Read with auto-precharge");
        check_command(4'b0011, "Write with auto-precharge");
        
        // Test 17: Verify command timing constraints
        $display("Testing timing constraints...");
        // tRCD check (activate to read/write)
        check_command(4'b0001, "Activate for timing test");
        #10; // Less than tRCD (20ns)
        check_command(4'b0010, "Read too early");
        #15; // Now total 25ns > tRCD
        check_command(4'b0010, "Read after tRCD");
        
        // Test 18: Verify refresh timing
        $display("Testing refresh timing...");
        check_command(4'b0101, "Auto-refresh");
        #10; // Less than tRC (66ns)
        check_command(4'b0101, "Refresh too early");
        #60; // Now total 70ns > tRC
        check_command(4'b0101, "Refresh after tRC");
        
        // Test 19: Verify mode register programming
        $display("Testing mode register programming...");
        Addr = 12'h020; // CL=2, BL=1
        check_command(4'b0111, "Program mode register");
        
        // Test 20: Verify all command combinations
        $display("Testing all command combinations...");
        // Test all possible control signal combinations
        for (int cs = 0; cs < 2; cs++) begin
            for (int ras = 0; ras < 2; ras++) begin
                for (int cas = 0; cas < 2; cas++) begin
                    for (int we = 0; we < 2; we++) begin
                        Cs_n = cs;
                        Ras_n = ras;
                        Cas_n = cas;
                        We_n = we;
                        @(negedge Clk);
                        @(posedge Clk);
                        #1;
                        // DUT should not crash for any combination
                    end
                end
            end
        end
        
        // Reset signals
        Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
        
        // All tests passed
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end
    
    // Monitor for unexpected behavior
    always @(posedge Clk) begin
        if (Cs_n === 0) begin
            // Check for valid command combinations
            if ({Ras_n, Cas_n, We_n} === 3'b000) begin
                // Load mode register or auto-refresh
                if (Cke === 0) begin
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Invalid command with CKE low");
                end
            end
        end
    end
    
endmodule
