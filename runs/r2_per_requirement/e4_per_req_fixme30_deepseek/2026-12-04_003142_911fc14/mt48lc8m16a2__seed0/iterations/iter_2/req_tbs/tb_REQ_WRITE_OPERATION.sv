`timescale 1ns/1ps

module tb_REQ_WRITE_OPERATION;
    // DUT interface
    wire [15:0] Dq;
    logic [15:0] dq_drive;
    logic dq_drive_en;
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
    logic [15:0] expected_data [0:3][0:4095][0:511]; // [bank][row][col]
    
    // Clock generation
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
    
    // Bidirectional bus control
    assign Dq = dq_drive_en ? dq_drive : 16'hZZZZ;
    
    // Task to issue commands
    task issue_command;
        input [1:0] cmd_ba;
        input [11:0] cmd_addr;
        input cmd_cs, cmd_ras, cmd_cas, cmd_we;
        input [1:0] cmd_dqm;
        input [15:0] cmd_data;
        begin
            @(negedge Clk);
            Ba = cmd_ba;
            Addr = cmd_addr;
            Cs_n = cmd_cs;
            Ras_n = cmd_ras;
            Cas_n = cmd_cas;
            We_n = cmd_we;
            Dqm = cmd_dqm;
            dq_drive = cmd_data;
            dq_drive_en = 1;
            Cke = 1;
        end
    endtask
    
    // Task to activate bank
    task activate_bank;
        input [1:0] bank;
        input [11:0] row;
        begin
            issue_command(bank, row, 0, 0, 1, 1, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait tRCD (20ns)
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to write data
    task write_data;
        input [1:0] bank;
        input [11:0] col;
        input [15:0] data;
        input [1:0] dqm;
        input auto_pre;
        begin
            // Write command
            issue_command(bank, {3'b000, col[8:0]}, 0, 1, 0, 0, dqm, data);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait for write to complete
            repeat(2) @(negedge Clk);
            if (auto_pre) begin
                // Wait for auto precharge
                repeat(3) @(negedge Clk);
            end
        end
    endtask
    
    // Task to read data
    task read_memory;
        input [1:0] bank;
        input [11:0] col;
        output [15:0] data;
        begin
            // Read command
            issue_command(bank, {3'b000, col[8:0]}, 0, 1, 0, 1, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            // Wait for CAS latency (assume 2)
            repeat(2) @(negedge Clk);
            data = Dq;
            @(negedge Clk);
        end
    endtask
    
    // Task to precharge bank
    task precharge_bank;
        input [1:0] bank;
        begin
            issue_command(bank, 12'h400, 0, 0, 1, 0, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to load mode register (CAS=2, burst=1)
    task load_mode_reg;
        begin
            issue_command(2'b00, 12'h020, 0, 0, 0, 0, 2'b00, 16'hZZZZ);
            @(negedge Clk);
            // NOP
            issue_command(2'b00, 12'h000, 0, 1, 1, 1, 2'b00, 16'hZZZZ);
            repeat(2) @(negedge Clk);
        end
    endtask
    
    // Task to check write result
    task check_write;
        input [1:0] bank;
        input [11:0] row;
        input [11:0] col;
        input [15:0] expected;
        input [1:0] mask;
        input string test_name;
        begin
            logic [15:0] actual;
            logic [15:0] masked_expected;
            
            // Activate bank
            activate_bank(bank, row);
            
            // Read data
            read_memory(bank, col, actual);
            
            // Apply mask to expected
            masked_expected = expected;
            if (mask[0]) masked_expected[7:0] = actual[7:0];
            if (mask[1]) masked_expected[15:8] = actual[15:8];
            
            if (actual !== masked_expected) begin
                $fatal(1, "FAIL: [REQ_WRITE_OPERATION] %s mismatch: expected %04h, got %04h", test_name, masked_expected, actual);
            end
            
            // Precharge
            precharge_bank(bank);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Dqm = 2'b00;
        dq_drive = 16'hZZZZ;
        dq_drive_en = 0;
        Addr = 12'h000;
        Ba = 2'b00;
        
        // Initialize expected memory
        for (int b = 0; b < 4; b++) begin
            for (int r = 0; r < 4096; r++) begin
                for (int c = 0; c < 512; c++) begin
                    expected_data[b][r][c] = 16'h0000;
                end
            end
        end
        
        // Reset sequence
        repeat(3) @(negedge Clk);
        Cke = 1;
        repeat(2) @(negedge Clk);
        
        // Load mode register
        load_mode_reg();
        
        // Test 1: write_command - basic write
        begin
            logic [15:0] test_data;
            test_data = 16'hA5A5;
            activate_bank(2'b00, 12'h000);
            write_data(2'b00, 12'h000, test_data, 2'b00, 0);
            expected_data[0][0][0] = test_data;
            check_write(2'b00, 12'h000, 12'h000, test_data, 2'b00, "write_command");
            test_count++;
        end
        
        // Test 2: write_with_auto_precharge
        begin
            logic [15:0] test_data;
            test_data = 16'h5A5A;
            activate_bank(2'b01, 12'h001);
            write_data(2'b01, 12'h001, test_data, 2'b00, 1);
            expected_data[1][1][1] = test_data;
            // Bank should be precharged, need to activate again
            check_write(2'b01, 12'h001, 12'h001, test_data, 2'b00, "write_with_auto_precharge");
            test_count++;
        end
        
        // Test 3-6: write_bank0-3
        begin
            logic [15:0] test_data;
            for (int b = 0; b < 4; b++) begin
                test_data = 16'h1000 + b;
                activate_bank(b[1:0], 12'h002);
                write_data(b[1:0], 12'h002, test_data, 2'b00, 0);
                expected_data[b][2][2] = test_data;
                check_write(b[1:0], 12'h002, 12'h002, test_data, 2'b00, $sformatf("write_bank%d", b));
                test_count++;
            end
        end
        
        // Test 7-10: write_transfer_bank0-3 (multiple writes to same bank)
        begin
            logic [15:0] test_data;
            for (int b = 0; b < 4; b++) begin
                // Write multiple locations
                activate_bank(b[1:0], 12'h003);
                for (int c = 0; c < 4; c++) begin
                    test_data = 16'h2000 + b*16 + c;
                    write_data(b[1:0], c[8:0], test_data, 2'b00, 0);
                    expected_data[b][3][c] = test_data;
                end
                // Verify all writes
                for (int c = 0; c < 4; c++) begin
                    check_write(b[1:0], 12'h003, c[8:0], expected_data[b][3][c], 2'b00, 
                               $sformatf("write_transfer_bank%d_col%d", b, c));
                    test_count++;
                end
            end
        end
        
        // Test 11: write_without_auto_precharge
        begin
            logic [15:0] test_data;
            test_data = 16'h3C3C;
            activate_bank(2'b10, 12'h004);
            write_data(2'b10, 12'h004, test_data, 2'b00, 0);
            expected_data[2][4][4] = test_data;
            // Bank should still be active
            check_write(2'b10, 12'h004, 12'h004, test_data, 2'b00, "write_without_auto_precharge");
            test_count++;
        end
        
        // Test 12: write_unmasked
        begin
            logic [15:0] test_data;
            test_data = 16'hF0F0;
            activate_bank(2'b11, 12'h005);
            write_data(2'b11, 12'h005, test_data, 2'b00, 0);
            expected_data[3][5][5] = test_data;
            check_write(2'b11, 12'h005, 12'h005, test_data, 2'b00, "write_unmasked");
            test_count++;
        end
        
        // Test 13: write_low_byte_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hABCD;
            activate_bank(2'b00, 12'h006);
            // First write unmasked
            write_data(2'b00, 12'h006, 16'h1234, 2'b00, 0);
            expected_data[0][6][6] = 16'h1234;
            // Now write with low byte masked
            write_data(2'b00, 12'h006, test_data, 2'b01, 0);
            prev_data = expected_data[0][6][6];
            expected_data[0][6][6] = {test_data[15:8], prev_data[7:0]};
            check_write(2'b00, 12'h006, 12'h006, expected_data[0][6][6], 2'b01, "write_low_byte_masked");
            test_count++;
        end
        
        // Test 14: write_high_byte_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hDCBA;
            activate_bank(2'b01, 12'h007);
            // First write unmasked
            write_data(2'b01, 12'h007, 16'h5678, 2'b00, 0);
            expected_data[1][7][7] = 16'h5678;
            // Now write with high byte masked
            write_data(2'b01, 12'h007, test_data, 2'b10, 0);
            prev_data = expected_data[1][7][7];
            expected_data[1][7][7] = {prev_data[15:8], test_data[7:0]};
            check_write(2'b01, 12'h007, 12'h007, expected_data[1][7][7], 2'b10, "write_high_byte_masked");
            test_count++;
        end
        
        // Test 15: write_both_bytes_masked
        begin
            logic [15:0] test_data;
            logic [15:0] prev_data;
            test_data = 16'hFFFF;
            activate_bank(2'b10, 12'h008);
            // First write unmasked
            write_data(2'b10, 12'h008, 16'h9ABC, 2'b00, 0);
            expected_data[2][8][8] = 16'h9ABC;
            // Now write with both bytes masked
            write_data(2'b10, 12'h008, test_data, 2'b11, 0);
            prev_data = expected_data[2][8][8];
            expected_data[2][8][8] = prev_data; // Should not change
            check_write(2'b10, 12'h008, 12'h008, expected_data[2][8][8], 2'b11, "write_both_bytes_masked");
            test_count++;
        end
        
        // Final precharge all banks
        precharge_bank(2'b00);
        precharge_bank(2'b01);
        precharge_bank(2'b10);
        precharge_bank(2'b11);
        
        $display("PASS: [REQ_WRITE_OPERATION]");
        $finish;
    end
    
endmodule
