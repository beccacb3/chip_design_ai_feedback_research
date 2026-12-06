`timescale 1ns/1ps

module tb_REQ_READ_OPERATION;
    // DUT interface signals
    tri [15:0] Dq;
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
    integer test_count = 0;
    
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
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
    // Task to issue commands
    task automatic issue_command;
        input logic cs, ras, cas, we;
        input logic [1:0] ba;
        input logic [11:0] addr;
        input logic [1:0] dqm;
        begin
            @(negedge Clk);
            #1;
            Cs_n = cs;
            Ras_n = ras;
            Cas_n = cas;
            We_n = we;
            Ba = ba;
            Addr = addr;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Task to initialize SDRAM
    task automatic init_sdram;
        begin
            // Initial state
            Cs_n = 1; Ras_n = 1; Cas_n = 1; We_n = 1;
            Cke = 1; Dqm = 2'b11; Addr = 0; Ba = 0;
            Dq = 16'hZ;
            
            // Wait for stabilization
            repeat (5) @(negedge Clk);
            
            // NOP commands
            repeat (5) begin
                issue_command(1, 1, 1, 1, 2'b00, 12'h000, 2'b11);
            end
            
            // Precharge all banks
            issue_command(0, 0, 1, 0, 2'b00, 12'h400, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Auto refresh (2 cycles)
            issue_command(0, 0, 0, 1, 2'b00, 12'h000, 2'b11);
            repeat (3) @(negedge Clk);
            issue_command(0, 0, 0, 1, 2'b00, 12'h000, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Load mode register: CAS latency 3, burst length 1
            issue_command(0, 0, 0, 0, 2'b00, 12'h030, 2'b11);
            repeat (3) @(negedge Clk);
        end
    endtask
    
    // Task to activate bank
    task automatic activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(0, 0, 1, 1, bank, row, 2'b11);
            repeat (3) @(negedge Clk); // tRCD
        end
    endtask
    
    // Task to write data
    task automatic write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        input [1:0] dqm;
        begin
            issue_command(0, 1, 0, 0, bank, col, dqm);
            @(negedge Clk);
            #1;
            Dq = data;
            @(negedge Clk);
            #1;
            Dq = 16'hZ;
        end
    endtask
    
    // Task to read data with expected value
    task automatic read_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] expected_data;
        input [1:0] dqm;
        input integer cas_latency;
        begin
            issue_command(0, 1, 0, 1, bank, col, dqm);
            
            // Wait for CAS latency
            repeat (cas_latency) @(negedge Clk);
            
            // Sample data
            @(posedge Clk);
            #2;
            if (dqm[0] && dqm[1]) begin
                if (Dq !== 16'hZ) begin
                    $fatal(1, "FAIL: [REQ_READ_OPERATION] DQ should be high-Z when both DQM bits are set");
                end
            end else begin
                if (dqm[0]) begin
                    if (Dq[15:8] !== expected_data[15:8]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Upper byte mismatch: expected %02h, got %02h", 
                               expected_data[15:8], Dq[15:8]);
                    end
                end else if (dqm[1]) begin
                    if (Dq[7:0] !== expected_data[7:0]) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Lower byte mismatch: expected %02h, got %02h",
                               expected_data[7:0], Dq[7:0]);
                    end
                end else begin
                    if (Dq !== expected_data) begin
                        $fatal(1, "FAIL: [REQ_READ_OPERATION] Data mismatch: expected %04h, got %04h",
                               expected_data, Dq);
                    end
                end
            end
            test_count++;
        end
    endtask
    
    // Task to precharge bank
    task automatic precharge_bank;
        input [1:0] bank;
        begin
            issue_command(0, 0, 1, 0, bank, 12'h000, 2'b11);
            repeat (3) @(negedge Clk); // tRP
        end
    endtask
    
    // Test scenario: read_command_cas_latency_3
    task automatic test_cas_latency_3;
        begin
            $display("Testing CAS latency 3...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hA5A5, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with CAS latency 3
            read_data(2'b00, 12'h000, 16'hA5A5, 2'b00, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: read_command_cas_latency_2
    task automatic test_cas_latency_2;
        begin
            $display("Testing CAS latency 2...");
            init_sdram();
            
            // Load mode register for CAS latency 2
            issue_command(0, 0, 0, 0, 2'b00, 12'h020, 2'b11);
            repeat (3) @(negedge Clk);
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h5A5A, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with CAS latency 2
            read_data(2'b00, 12'h000, 16'h5A5A, 2'b00, 2);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: read_with_auto_precharge
    task automatic test_read_auto_precharge;
        begin
            $display("Testing read with auto precharge...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'h1234, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with auto precharge (A10 = 1)
            issue_command(0, 1, 0, 1, 2'b00, 12'h400, 2'b00);
            repeat (3) @(negedge Clk);
            
            // Sample data
            @(posedge Clk);
            #2;
            if (Dq !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_READ_OPERATION] Auto precharge read data mismatch: expected %04h, got %04h",
                       16'h1234, Dq);
            end
            test_count++;
            
            // Wait for auto precharge to complete
            repeat (5) @(negedge Clk);
        end
    endtask
    
    // Test scenario: read_bank0 through read_bank3
    task automatic test_read_all_banks;
        begin
            $display("Testing read from all banks...");
            init_sdram();
            
            // Test each bank
            for (int bank = 0; bank < 4; bank++) begin
                logic [1:0] bank_sel;
                logic [15:0] test_data;
                bank_sel = bank[1:0];
                test_data = 16'h1000 + bank;
                
                // Activate bank
                activate_bank(bank_sel, 12'h000);
                
                // Write test data
                write_data(bank_sel, 12'h000, test_data, 2'b00);
                repeat (2) @(negedge Clk);
                
                // Read back
                read_data(bank_sel, 12'h000, test_data, 2'b00, 3);
                
                // Precharge
                precharge_bank(bank_sel);
            end
        end
    endtask
    
    // Test scenario: read_transfer_bank0 through read_transfer_bank3
    task automatic test_read_transfer;
        begin
            $display("Testing read transfer between banks...");
            init_sdram();
            
            // Activate all banks
            for (int bank = 0; bank < 4; bank++) begin
                activate_bank(bank[1:0], 12'h000);
            end
            
            // Write different data to each bank
            for (int bank = 0; bank < 4; bank++) begin
                write_data(bank[1:0], 12'h000, 16'h2000 + bank, 2'b00);
                repeat (1) @(negedge Clk);
            end
            
            // Read from each bank
            for (int bank = 0; bank < 4; bank++) begin
                read_data(bank[1:0], 12'h000, 16'h2000 + bank, 2'b00, 3);
                repeat (1) @(negedge Clk);
            end
            
            // Precharge all banks
            for (int bank = 0; bank < 4; bank++) begin
                precharge_bank(bank[1:0]);
            end
        end
    endtask
    
    // Test scenario: read_without_auto_precharge
    task automatic test_read_no_auto_precharge;
        begin
            $display("Testing read without auto precharge...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hDEAD, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read without auto precharge (A10 = 0)
            read_data(2'b00, 12'h000, 16'hDEAD, 2'b00, 3);
            
            // Bank should still be active, verify by reading again
            read_data(2'b00, 12'h000, 16'hDEAD, 2'b00, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test data masking
    task automatic test_data_masking;
        begin
            $display("Testing data masking...");
            init_sdram();
            
            // Activate bank 0, row 0
            activate_bank(2'b00, 12'h000);
            
            // Write test data
            write_data(2'b00, 12'h000, 16'hABCD, 2'b00);
            repeat (2) @(negedge Clk);
            
            // Read with upper byte masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b01, 3);
            
            // Read with lower byte masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b10, 3);
            
            // Read with both bytes masked
            read_data(2'b00, 12'h000, 16'hABCD, 2'b11, 3);
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        Dq = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 1;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b11;
        
        // Run all test scenarios
        test_cas_latency_3();
        test_cas_latency_2();
        test_read_auto_precharge();
        test_read_all_banks();
        test_read_transfer();
        test_read_no_auto_precharge();
        test_data_masking();
        
        // Report results
        $display("PASS: [REQ_READ_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_READ_OPERATION] Simulation timeout");
    end

endmodule
