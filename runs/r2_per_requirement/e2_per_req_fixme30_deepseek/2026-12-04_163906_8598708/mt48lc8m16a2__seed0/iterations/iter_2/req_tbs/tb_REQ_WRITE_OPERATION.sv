`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    // DUT interface
    wire [15:0] Dq;
    logic [15:0] dq_drive;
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
    logic [15:0] expected_data [4][12][512]; // [bank][row][col]
    logic [15:0] read_data;
    integer row, col, bank;
    
    // Continuous assignment for Dq inout
    assign Dq = dq_drive;
    
    // Clock generation (10ns period)
    initial Clk = 0;
    always #5 Clk = ~Clk;
    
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
    
    // Initialize expected memory
    initial begin
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 12; r++) begin
                for (int c = 0; c < 512; c++) begin
                    expected_data[b][r][c] = 16'h0000;
                end
            end
        end
    end
    
    // Task to wait for timing requirements
    task wait_cycles;
        input integer cycles;
        begin
            repeat (cycles) @(posedge Clk);
            #1;
        end
    endtask
    
    // Task to issue commands
    task issue_command;
        input [1:0] cmd_ba;
        input [11:0] cmd_addr;
        input cmd_cs, cmd_ras, cmd_cas, cmd_we;
        input [1:0] cmd_dqm;
        begin
            @(negedge Clk);
            Ba = cmd_ba;
            Addr = cmd_addr;
            Cs_n = cmd_cs;
            Ras_n = cmd_ras;
            Cas_n = cmd_cas;
            We_n = cmd_we;
            Dqm = cmd_dqm;
            Cke = 1;
        end
    endtask
    
    // Task to precharge bank
    task precharge_bank;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 0, 1, 0, 2'b00);
            wait_cycles(2); // tRP = 20ns
        end
    endtask
    
    // Task to activate bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row_addr;
        begin
            issue_command(bank, row_addr, 0, 0, 1, 1, 2'b00);
            wait_cycles(2); // tRCD = 20ns
        end
    endtask
    
    // Task to load mode register
    task load_mode_reg;
        input [11:0] mode;
        begin
            issue_command(2'b00, mode, 0, 0, 0, 0, 2'b00);
            wait_cycles(2); // tMRD = 2ns
        end
    endtask
    
    // Task to write data
    task write_data;
        input [1:0] bank;
        input [11:0] col_addr;
        input [15:0] data;
        input [1:0] mask;
        input auto_pre;
        begin
            // Write command: CS=0, RAS=1, CAS=0, WE=0
            issue_command(bank, {col_addr[8:0], 3'b000}, 0, 1, 0, 0, mask);
            wait_cycles(1);
            // Drive data on DQ
            dq_drive = data;
            wait_cycles(1);
            dq_drive = 16'hZ;
            
            // Update expected memory
            if (!mask[0]) expected_data[bank][row][col_addr[8:0]][7:0] = data[7:0];
            if (!mask[1]) expected_data[bank][row][col_addr[8:0]][15:8] = data[15:8];
            
            // Handle auto precharge
            if (auto_pre) begin
                wait_cycles(3); // Wait for auto precharge to complete
            end
        end
    endtask
    
    // Task to read data
    task read_data_task;
        input [1:0] bank;
        input [11:0] col_addr;
        output [15:0] data_out;
        begin
            // Read command: CS=0, RAS=1, CAS=0, WE=1
            issue_command(bank, {col_addr[8:0], 3'b000}, 0, 1, 0, 1, 2'b00);
            wait_cycles(3); // CAS latency = 2 + margin
            data_out = Dq;
        end
    endtask
    
    // Test scenario: write_command
    task test_write_command;
        begin
            $display("Testing write_command...");
            // Initialize
            precharge_bank(2'b00);
            load_mode_reg(12'h020); // CAS=2, burst=1
            activate_bank(2'b00, 12'h000);
            
            // Write to bank 0, row 0, col 0
            write_data(2'b00, 12'h000, 16'hA5A5, 2'b00, 0);
            
            // Read back and verify
            read_data_task(2'b00, 12'h000, read_data);
            if (read_data !== 16'hA5A5) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_command: expected 16'hA5A5, got %h", read_data);
            end
            
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_with_auto_precharge
    task test_write_with_auto_precharge;
        begin
            $display("Testing write_with_auto_precharge...");
            precharge_bank(2'b01);
            activate_bank(2'b01, 12'h001);
            
            // Write with auto precharge
            write_data(2'b01, 12'h001, 16'h1234, 2'b00, 1);
            
            // Wait for auto precharge
            wait_cycles(5);
            
            // Reactivate and read back
            activate_bank(2'b01, 12'h001);
            read_data_task(2'b01, 12'h001, read_data);
            if (read_data !== 16'h1234) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_with_auto_precharge: expected 16'h1234, got %h", read_data);
            end
            
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_bank0
    task test_write_bank0;
        begin
            $display("Testing write_bank0...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h002);
            write_data(2'b00, 12'h002, 16'h1111, 2'b00, 0);
            read_data_task(2'b00, 12'h002, read_data);
            if (read_data !== 16'h1111) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank0: expected 16'h1111, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_bank1
    task test_write_bank1;
        begin
            $display("Testing write_bank1...");
            precharge_bank(2'b01);
            activate_bank(2'b01, 12'h003);
            write_data(2'b01, 12'h003, 16'h2222, 2'b00, 0);
            read_data_task(2'b01, 12'h003, read_data);
            if (read_data !== 16'h2222) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank1: expected 16'h2222, got %h", read_data);
            end
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_bank2
    task test_write_bank2;
        begin
            $display("Testing write_bank2...");
            precharge_bank(2'b10);
            activate_bank(2'b10, 12'h004);
            write_data(2'b10, 12'h004, 16'h3333, 2'b00, 0);
            read_data_task(2'b10, 12'h004, read_data);
            if (read_data !== 16'h3333) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank2: expected 16'h3333, got %h", read_data);
            end
            precharge_bank(2'b10);
        end
    endtask
    
    // Test scenario: write_bank3
    task test_write_bank3;
        begin
            $display("Testing write_bank3...");
            precharge_bank(2'b11);
            activate_bank(2'b11, 12'h005);
            write_data(2'b11, 12'h005, 16'h4444, 2'b00, 0);
            read_data_task(2'b11, 12'h005, read_data);
            if (read_data !== 16'h4444) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_bank3: expected 16'h4444, got %h", read_data);
            end
            precharge_bank(2'b11);
        end
    endtask
    
    // Test scenario: write_transfer_bank0
    task test_write_transfer_bank0;
        begin
            $display("Testing write_transfer_bank0...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h006);
            // Write multiple locations
            write_data(2'b00, 12'h006, 16'hAAAA, 2'b00, 0);
            write_data(2'b00, 12'h007, 16'hBBBB, 2'b00, 0);
            write_data(2'b00, 12'h008, 16'hCCCC, 2'b00, 0);
            
            // Read back and verify
            read_data_task(2'b00, 12'h006, read_data);
            if (read_data !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hAAAA, got %h", read_data);
            end
            read_data_task(2'b00, 12'h007, read_data);
            if (read_data !== 16'hBBBB) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hBBBB, got %h", read_data);
            end
            read_data_task(2'b00, 12'h008, read_data);
            if (read_data !== 16'hCCCC) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank0: expected 16'hCCCC, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_transfer_bank1
    task test_write_transfer_bank1;
        begin
            $display("Testing write_transfer_bank1...");
            precharge_bank(2'b01);
            activate_bank(2'b01, 12'h009);
            write_data(2'b01, 12'h009, 16'hDDDD, 2'b00, 0);
            write_data(2'b01, 12'h00A, 16'hEEEE, 2'b00, 0);
            write_data(2'b01, 12'h00B, 16'hFFFF, 2'b00, 0);
            
            read_data_task(2'b01, 12'h009, read_data);
            if (read_data !== 16'hDDDD) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hDDDD, got %h", read_data);
            end
            read_data_task(2'b01, 12'h00A, read_data);
            if (read_data !== 16'hEEEE) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hEEEE, got %h", read_data);
            end
            read_data_task(2'b01, 12'h00B, read_data);
            if (read_data !== 16'hFFFF) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank1: expected 16'hFFFF, got %h", read_data);
            end
            precharge_bank(2'b01);
        end
    endtask
    
    // Test scenario: write_transfer_bank2
    task test_write_transfer_bank2;
        begin
            $display("Testing write_transfer_bank2...");
            precharge_bank(2'b10);
            activate_bank(2'b10, 12'h00C);
            write_data(2'b10, 12'h00C, 16'h1010, 2'b00, 0);
            write_data(2'b10, 12'h00D, 16'h2020, 2'b00, 0);
            write_data(2'b10, 12'h00E, 16'h3030, 2'b00, 0);
            
            read_data_task(2'b10, 12'h00C, read_data);
            if (read_data !== 16'h1010) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h1010, got %h", read_data);
            end
            read_data_task(2'b10, 12'h00D, read_data);
            if (read_data !== 16'h2020) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h2020, got %h", read_data);
            end
            read_data_task(2'b10, 12'h00E, read_data);
            if (read_data !== 16'h3030) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank2: expected 16'h3030, got %h", read_data);
            end
            precharge_bank(2'b10);
        end
    endtask
    
    // Test scenario: write_transfer_bank3
    task test_write_transfer_bank3;
        begin
            $display("Testing write_transfer_bank3...");
            precharge_bank(2'b11);
            activate_bank(2'b11, 12'h00F);
            write_data(2'b11, 12'h00F, 16'h4040, 2'b00, 0);
            write_data(2'b11, 12'h010, 16'h5050, 2'b00, 0);
            write_data(2'b11, 12'h011, 16'h6060, 2'b00, 0);
            
            read_data_task(2'b11, 12'h00F, read_data);
            if (read_data !== 16'h4040) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h4040, got %h", read_data);
            end
            read_data_task(2'b11, 12'h010, read_data);
            if (read_data !== 16'h5050) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h5050, got %h", read_data);
            end
            read_data_task(2'b11, 12'h011, read_data);
            if (read_data !== 16'h6060) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_transfer_bank3: expected 16'h6060, got %h", read_data);
            end
            precharge_bank(2'b11);
        end
    endtask
    
    // Test scenario: write_without_auto_precharge
    task test_write_without_auto_precharge;
        begin
            $display("Testing write_without_auto_precharge...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h012);
            write_data(2'b00, 12'h012, 16'h7070, 2'b00, 0);
            
            // Bank should still be active
            read_data_task(2'b00, 12'h012, read_data);
            if (read_data !== 16'h7070) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_without_auto_precharge: expected 16'h7070, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_unmasked
    task test_write_unmasked;
        begin
            $display("Testing write_unmasked...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h013);
            write_data(2'b00, 12'h013, 16'h8080, 2'b00, 0);
            read_data_task(2'b00, 12'h013, read_data);
            if (read_data !== 16'h8080) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_unmasked: expected 16'h8080, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_low_byte_masked
    task test_write_low_byte_masked;
        begin
            $display("Testing write_low_byte_masked...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h014);
            // First write known data
            write_data(2'b00, 12'h014, 16'hFFFF, 2'b00, 0);
            // Now write with low byte masked
            write_data(2'b00, 12'h014, 16'h00AA, 2'b01, 0);
            
            read_data_task(2'b00, 12'h014, read_data);
            if (read_data[15:8] !== 8'h00 || read_data[7:0] !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_low_byte_masked: expected 16'h00FF, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_high_byte_masked
    task test_write_high_byte_masked;
        begin
            $display("Testing write_high_byte_masked...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h015);
            // First write known data
            write_data(2'b00, 12'h015, 16'hFFFF, 2'b00, 0);
            // Now write with high byte masked
            write_data(2'b00, 12'h015, 16'hAA00, 2'b10, 0);
            
            read_data_task(2'b00, 12'h015, read_data);
            if (read_data[15:8] !== 8'hFF || read_data[7:0] !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_high_byte_masked: expected 16'hFF00, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Test scenario: write_both_bytes_masked
    task test_write_both_bytes_masked;
        begin
            $display("Testing write_both_bytes_masked...");
            precharge_bank(2'b00);
            activate_bank(2'b00, 12'h016);
            // First write known data
            write_data(2'b00, 12'h016, 16'hABCD, 2'b00, 0);
            // Now write with both bytes masked
            write_data(2'b00, 12'h016, 16'h1234, 2'b11, 0);
            
            read_data_task(2'b00, 12'h016, read_data);
            if (read_data !== 16'hABCD) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] write_both_bytes_masked: expected 16'hABCD, got %h", read_data);
            end
            precharge_bank(2'b00);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        dq_drive = 16'hZ;
        Addr = 12'h000;
        Ba = 2'b00;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        
        // Wait for reset
        wait_cycles(2);
        
        // Run all test scenarios
        test_write_command();
        test_write_with_auto_precharge();
        test_write_bank0();
        test_write_bank1();
        test_write_bank2();
        test_write_bank3();
        test_write_transfer_bank0();
        test_write_transfer_bank1();
        test_write_transfer_bank2();
        test_write_transfer_bank3();
        test_write_without_auto_precharge();
        test_write_unmasked();
        test_write_low_byte_masked();
        test_write_high_byte_masked();
        test_write_both_bytes_masked();
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_WRITE_OPERATION] Testbench timeout");
    end

endmodule
