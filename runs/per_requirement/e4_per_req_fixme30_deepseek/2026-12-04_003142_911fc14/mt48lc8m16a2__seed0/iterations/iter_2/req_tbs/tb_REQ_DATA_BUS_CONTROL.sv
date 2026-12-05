`timescale 1ns/1ps

module tb_REQ_DATA_BUS_CONTROL;
    // DUT interface signals
    wire [15:0] Dq;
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
    logic [15:0] dq_drive;
    logic [15:0] expected_data;
    logic [15:0] write_data;
    integer      test_count;
    
    // Drive Dq through continuous assignment
    assign Dq = dq_drive;
    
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
    
    // Command definitions
    localparam NOP     = 4'b0111;
    localparam ACTIVE  = 4'b0011;
    localparam READ    = 4'b0101;
    localparam WRITE   = 4'b0100;
    localparam PRECHARGE = 4'b0010;
    localparam LOAD_MODE = 4'b0000;
    localparam REFRESH = 4'b0001;
    
    // Mode register settings: CAS latency = 2, burst length = 1
    localparam MODE_REG = 12'b000000010010;
    
    // Task to issue commands
    task issue_command;
        input [3:0] cmd;
        input [11:0] addr;
        input [1:0] bank;
        input [1:0] dqm;
        begin
            @(negedge Clk);
            Cs_n = cmd[3];
            Ras_n = cmd[2];
            Cas_n = cmd[1];
            We_n = cmd[0];
            Addr = addr;
            Ba = bank;
            Dqm = dqm;
            Cke = 1;
        end
    endtask
    
    // Task to wait N clock cycles
    task wait_clocks;
        input integer n;
        begin
            repeat (n) @(negedge Clk);
        end
    endtask
    
    // Initialize SDRAM
    task init_sdram;
        begin
            // Precharge all banks
            issue_command(PRECHARGE, 12'h400, 2'b00, 2'b00);
            wait_clocks(1);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(3); // Wait tRP (20ns = 2 clocks)
            
            // Load mode register
            issue_command(LOAD_MODE, MODE_REG, 2'b00, 2'b00);
            wait_clocks(1);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(3); // Wait tMRD (2 clocks)
            
            // Activate bank 0, row 0
            issue_command(ACTIVE, 12'h000, 2'b00, 2'b00);
            wait_clocks(1);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(3); // Wait tRCD (20ns = 2 clocks)
        end
    endtask
    
    // Task to write data to a column
    task write_data_to_col;
        input [8:0] col;
        input [15:0] data;
        begin
            issue_command(WRITE, {3'b000, col}, 2'b00, 2'b00);
            @(negedge Clk);
            dq_drive = data;
            @(negedge Clk);
            dq_drive = 16'hZ;
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(2);
        end
    endtask
    
    // Task to read data from a column with DQM mask
    task read_data_from_col;
        input [8:0] col;
        input [1:0] dqm_mask;
        begin
            issue_command(READ, {3'b000, col}, 2'b00, dqm_mask);
            wait_clocks(1);
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(3); // Wait for CAS latency (2 clocks) + settle
        end
    endtask
    
    // Initialize
    initial begin
        test_count = 0;
        dq_drive = 16'hZ;
        Cke = 0;
        Cs_n = 1;
        Ras_n = 1;
        Cas_n = 1;
        We_n = 1;
        Addr = 0;
        Ba = 0;
        Dqm = 2'b00;
        
        // Wait for reset
        wait_clocks(5);
        
        // Initialize SDRAM
        init_sdram();
        
        // Test scenarios
        test_read_output_enabled();
        test_output_disabled_driver_released();
        test_read_unmasked();
        test_read_low_byte_masked();
        test_read_high_byte_masked();
        test_read_both_bytes_masked();
        
        $display("PASS: [REQ_DATA_BUS_CONTROL]");
        $finish;
    end
    
    // Test: Read output enabled
    task test_read_output_enabled;
        begin
            // Write data
            write_data = 16'hA5A5;
            write_data_to_col(9'h000, write_data);
            
            // Read data
            read_data_from_col(9'h000, 2'b00);
            
            // Check output
            if (Dq !== write_data) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_output_enabled - Expected %h, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Output disabled driver released
    task test_output_disabled_driver_released;
        begin
            // Issue NOP to disable output
            issue_command(NOP, 12'h000, 2'b00, 2'b00);
            wait_clocks(3);
            
            // Check high-impedance
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] output_disabled_driver_released - Expected high-Z, got %h", Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read unmasked
    task test_read_unmasked;
        begin
            // Write data
            write_data = 16'h3C3C;
            write_data_to_col(9'h001, write_data);
            
            // Read with no mask
            read_data_from_col(9'h001, 2'b00);
            
            if (Dq !== write_data) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_unmasked - Expected %h, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read low byte masked
    task test_read_low_byte_masked;
        begin
            // Write data
            write_data = 16'hF0F0;
            write_data_to_col(9'h002, write_data);
            
            // Read with low byte masked
            read_data_from_col(9'h002, 2'b01);
            
            // Expected: high byte valid, low byte high-Z
            if (Dq[15:8] !== write_data[15:8] || Dq[7:0] !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_low_byte_masked - Expected %h with low byte Z, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read high byte masked
    task test_read_high_byte_masked;
        begin
            // Write data
            write_data = 16'h0FF0;
            write_data_to_col(9'h003, write_data);
            
            // Read with high byte masked
            read_data_from_col(9'h003, 2'b10);
            
            // Expected: low byte valid, high byte high-Z
            if (Dq[7:0] !== write_data[7:0] || Dq[15:8] !== 8'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_high_byte_masked - Expected %h with high byte Z, got %h", write_data, Dq);
            end
            test_count++;
        end
    endtask
    
    // Test: Read both bytes masked
    task test_read_both_bytes_masked;
        begin
            // Write data
            write_data = 16'h55AA;
            write_data_to_col(9'h004, write_data);
            
            // Read with both bytes masked
            read_data_from_col(9'h004, 2'b11);
            
            // Expected: both bytes high-Z
            if (Dq !== 16'hZ) begin
                $fatal(1, "FAIL: [REQ_DATA_BUS_CONTROL] read_both_bytes_masked - Expected high-Z, got %h", Dq);
            end
            test_count++;
        end
    endtask
    
endmodule
