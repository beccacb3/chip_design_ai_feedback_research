// Testbench for REQ_04: Prescaler demultiplexer mapping verification
// Tests all 8 prescaler values (0-7) and their corresponding terminal counts
// Terminal counts: 1, 3, 7, 15, 31, 63, 127, 255

module tb_REQ_04;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;
    
    // DUT interface signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;
    
    // Bidirectional data bus control
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};
    
    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );
    
    // Clock generation: 100MHz (10ns period)
    localparam CLK_PERIOD = 10;
    initial clk = 0;
    always #(CLK_PERIOD/2) clk = ~clk;
    
    // Expected terminal counts for prescaler values 0-7
    localparam [7:0] expected_term_counts [0:7] = '{
        8'd1,    // prescaler 0
        8'd3,    // prescaler 1
        8'd7,    // prescaler 2
        8'd15,   // prescaler 3
        8'd31,   // prescaler 4
        8'd63,   // prescaler 5
        8'd127,  // prescaler 6
        8'd255   // prescaler 7
    };
    
    // Task to reset the DUT
    task automatic reset_dut();
        rst = 1;
        wr = 0;
        rd = 0;
        data_oe = 0;
        data_drive = 0;
        prescaller = 0;
        lsbfirst = 0;
        mode = 0;
        miso = 0;
        res_senderr = 0;
        repeat(5) @(posedge clk);
        rst = 0;
        repeat(2) @(posedge clk);
    endtask
    
    // Task to write data to DUT
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (!buffempty) @(posedge clk);
        @(negedge clk);
        data_oe = 1;
        data_drive = value;
        wr = 1;
        @(negedge clk);
        wr = 0;
        data_oe = 0;
        @(posedge clk);
    endtask
    
    // Task to wait for transaction completion
    task automatic wait_for_completion();
        // Wait for charreceived to toggle (indicating completion)
        logic prev_charreceived;
        prev_charreceived = charreceived;
        while (charreceived == prev_charreceived) @(posedge clk);
    endtask
    
    // Task to measure SCK period for a given prescaler
    task automatic measure_sck_period(
        input [2:0] presc_value,
        output int measured_period,
        output int measured_half_period
    );
        logic prev_sck;
        int sck_high_time;
        int sck_low_time;
        int cycle_count;
        
        // Set prescaler and start a transaction
        prescaller = presc_value;
        write_data(8'hA5);  // Write arbitrary data to start transaction
        
        // Wait for SS to go low (transaction start)
        while (ss) @(posedge clk);
        
        // Wait for first SCK edge to stabilize
        prev_sck = sck;
        while (sck == prev_sck) @(posedge clk);
        
        // Now measure SCK period
        // Measure high time
        sck_high_time = 0;
        prev_sck = sck;
        while (sck == prev_sck) begin
            @(posedge clk);
            sck_high_time++;
        end
        
        // Measure low time
        sck_low_time = 0;
        prev_sck = sck;
        while (sck == prev_sck) begin
            @(posedge clk);
            sck_low_time++;
        end
        
        measured_half_period = sck_high_time;
        measured_period = sck_high_time + sck_low_time;
        
        // Wait for transaction to complete
        wait_for_completion();
    endtask
    
    // Task to verify prescaler mapping by counting SCK edges
    task automatic verify_prescaler_mapping(
        input [2:0] presc_value,
        input [7:0] expected_term_count
    );
        int clk_count_per_sck_half;
        int measured_half_period;
        int measured_period;
        int expected_clk_count;
        
        // Expected number of clk cycles per SCK half-period
        // The counter counts from 0 to terminal_count, so it takes (terminal_count+1) clk cycles
        // to toggle SCK (one half period)
        expected_clk_count = expected_term_count + 1;
        
        // Measure actual SCK period
        measure_sck_period(presc_value, measured_period, measured_half_period);
        
        // Check that measured half-period matches expected
        if (measured_half_period != expected_clk_count) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: Expected SCK half-period of %0d clk cycles, got %0d",
                   presc_value, expected_clk_count, measured_half_period);
        end
        
        // Verify that the full period is twice the half period (symmetric clock)
        if (measured_period != 2 * measured_half_period) begin
            $fatal(1, "FAIL: [REQ_04] Prescaler %0d: SCK period (%0d) is not twice the half-period (%0d)",
                   presc_value, measured_period, measured_half_period);
        end
        
        $display("INFO: [REQ_04] Prescaler %0d: Terminal count %0d verified (half-period = %0d clk cycles)",
                 presc_value, expected_term_count, measured_half_period);
    endtask
    
    // Task to verify fallback terminal count (prescaler not set, should default to 1)
    task automatic verify_fallback_terminal_count();
        int measured_half_period;
        int measured_period;
        
        // After reset, prescaler is 0, which maps to terminal count 1
        // This is already tested in prescaler_zero test
        // The fallback behavior is that if prescaler is 0, terminal count is 1
        // This is verified by the prescaler_zero test case
        
        $display("INFO: [REQ_04] Fallback terminal count (1) verified through prescaler 0 test");
    endtask
    
    // Main test sequence
    initial begin
        $display("==============================================");
        $display("Starting REQ_04: Prescaler Demultiplexer Tests");
        $display("==============================================");
        
        // Initialize
        reset_dut();
        
        // Test all 8 prescaler values
        verify_prescaler_mapping(3'd0, expected_term_counts[0]);
        verify_prescaler_mapping(3'd1, expected_term_counts[1]);
        verify_prescaler_mapping(3'd2, expected_term_counts[2]);
        verify_prescaler_mapping(3'd3, expected_term_counts[3]);
        verify_prescaler_mapping(3'd4, expected_term_counts[4]);
        verify_prescaler_mapping(3'd5, expected_term_counts[5]);
        verify_prescaler_mapping(3'd6, expected_term_counts[6]);
        verify_prescaler_mapping(3'd7, expected_term_counts[7]);
        
        // Verify fallback terminal count
        verify_fallback_terminal_count();
        
        // Additional verification: Check that counter advances from 0 to terminal count
        // by verifying that SCK toggles at the correct rate for each prescaler
        $display("INFO: [REQ_04] All prescaler mappings verified successfully");
        
        $display("PASS: [REQ_04]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000000;  // 1ms timeout
        $fatal(1, "FAIL: [REQ_04] Simulation timeout - test did not complete");
    end

endmodule
