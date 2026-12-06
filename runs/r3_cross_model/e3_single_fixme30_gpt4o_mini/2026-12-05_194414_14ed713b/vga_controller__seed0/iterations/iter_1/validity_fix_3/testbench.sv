module tb_vga_controller;

    // Parameters
    localparam CLK_PERIOD = 20; // 50 MHz clock period
    localparam H_VISIBLE = 640;
    localparam H_FRONT_PORCH = 16;
    localparam H_SYNC_PULSE = 96;
    localparam H_BACK_PORCH = 48;
    localparam H_TOTAL = H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE + H_BACK_PORCH;
    localparam V_VISIBLE = 480;
    localparam V_FRONT_PORCH = 10;
    localparam V_SYNC_PULSE = 2;
    localparam V_BACK_PORCH = 33;
    localparam V_TOTAL = V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE + V_BACK_PORCH;

    // DUT signals
    reg reset_n;
    reg clk_50;
    reg [8:0] SW;
    reg [2:0] pixel;
    reg [2:0] read_data;
    wire [3:0] VGA_R;
    wire [3:0] VGA_G;
    wire [3:0] VGA_B;
    wire [9:0] LEDR;
    wire VGA_VS;
    wire VGA_HS;
    wire [10:0] read_addr;

    // Instantiate the DUT
    vga_controller dut (
        .reset_n(reset_n),
        .clk_50(clk_50),
        .pixel(pixel),
        .read_data(read_data),
        .SW(SW),
        .VGA_R(VGA_R),
        .VGA_G(VGA_G),
        .VGA_B(VGA_B),
        .LEDR(LEDR),
        .VGA_VS(VGA_VS),
        .VGA_HS(VGA_HS),
        .read_addr(read_addr)
    );

    // Clock generation
    initial begin
        clk_50 = 0;
        forever #(CLK_PERIOD / 2) clk_50 = ~clk_50;
    end

    // Test procedure
    initial begin
        // Initialize signals
        reset_n = 0;
        SW = 0;
        pixel = 0;
        read_data = 0;

        // Apply reset
        #(CLK_PERIOD) reset_n = 1;

        // Allow time for DUT to stabilize after reset
        #(CLK_PERIOD * 2);

        // Test cases
        test_clk_div_reset();
        test_horizontal_counter_reset();
        test_horizontal_sync_timing();
        test_vertical_counter_reset();
        test_vertical_sync_timing();
        test_pixel_output_blank();
        test_pixel_output_visible();
        test_read_addr_generation();
        test_visible_region_detection();
        test_led_status_output();

        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test clock division and reset
    task test_clk_div_reset();
        @(negedge reset_n);
        if (clk_50 !== 0) 
            $fatal(1, "[REQ_CLK_DIV_RESET] FAIL: clk_50 should be 0 on reset");

        // Release reset and check clk_50 toggles
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Wait for two clock cycles
        if (clk_50 === 0) 
            $fatal(1, "[REQ_CLK_DIV_RESET] FAIL: clk_50 should toggle after reset");
    endtask

    // Task to test horizontal counter reset
    task test_horizontal_counter_reset();
        @(negedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to reset
        if (dut.hc !== 0) 
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: hc should be 0 on reset");
        if (dut.VGA_HS !== 1) 
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: VGA_HS should be high on reset");
        if (dut.vsenable !== 0) 
            $fatal(1, "[REQ_HORIZONTAL_COUNTER_RESET] FAIL: vsenable should be 0 on reset");
    endtask

    // Task to test horizontal sync timing
    task test_horizontal_sync_timing();
        integer i;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (i = 0; i < H_TOTAL; i++) begin
            @(posedge clk_50);
            if (i < H_VISIBLE && dut.VGA_HS !== 1) 
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be high in visible region");
            if (i >= H_VISIBLE && i < (H_VISIBLE + H_FRONT_PORCH) && dut.VGA_HS !== 1) 
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be high in front porch");
            if (i >= (H_VISIBLE + H_FRONT_PORCH) && i < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) && dut.VGA_HS !== 0) 
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be low during sync pulse");
            if (i >= (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE) && i < H_TOTAL && dut.VGA_HS !== 1) 
                $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] FAIL: VGA_HS should be high in back porch");
        end
    endtask

    // Task to test vertical counter reset
    task test_vertical_counter_reset();
        @(negedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to reset
        if (dut.vc !== 0) 
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: vc should be 0 on reset");
        if (dut.VGA_VS !== 1) 
            $fatal(1, "[REQ_VERTICAL_COUNTER_RESET] FAIL: VGA_VS should be high on reset");
    endtask

    // Task to test vertical sync timing
    task test_vertical_sync_timing();
        integer j;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (j = 0; j < V_TOTAL; j++) begin
            @(posedge clk_50);
            if (j < V_VISIBLE && dut.VGA_VS !== 1) 
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be high in visible region");
            if (j >= V_VISIBLE && j < (V_VISIBLE + V_FRONT_PORCH) && dut.VGA_VS !== 1) 
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be high in front porch");
            if (j >= (V_VISIBLE + V_FRONT_PORCH) && j < (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE) && dut.VGA_VS !== 0) 
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be low during sync pulse");
            if (j >= (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE) && j < V_TOTAL && dut.VGA_VS !== 1) 
                $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] FAIL: VGA_VS should be high in back porch");
        end
    endtask

    // Task to test pixel output blanking
    task test_pixel_output_blank();
        integer k;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (k = 0; k < (H_TOTAL * V_TOTAL); k++) begin
            @(posedge clk_50);
            if (dut.vidon === 0) begin
                if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0) 
                    $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] FAIL: RGB should be 0 during blanking");
            end
        end
    endtask

    // Task to test pixel output visible
    task test_pixel_output_visible();
        integer m;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (m = 0; m < (H_VISIBLE * V_VISIBLE); m++) begin
            @(posedge clk_50);
            if (dut.vidon === 1 && m < (H_VISIBLE * V_VISIBLE)) begin
                if (VGA_R !== dut.vid_data[11:8] || VGA_G !== dut.vid_data[7:4] || VGA_B !== dut.vid_data[3:0]) 
                    $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] FAIL: RGB should match vid_data in visible region");
            end
        end
    endtask

    // Task to test read address generation
    task test_read_addr_generation();
        integer n;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (n = 0; n < (H_VISIBLE * V_VISIBLE); n++) begin
            @(posedge clk_50);
            if (n < (400 * 480)) begin
                if (dut.read_addr !== (n % 400) / 10 + (n / 400) / 10 * 48) 
                    $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr calculation incorrect");
            end else begin
                if (dut.read_addr !== 0) 
                    $fatal(1, "[REQ_READ_ADDR_GENERATION] FAIL: read_addr should be 0 outside active area");
            end
        end
    endtask

    // Task to test visible region detection
    task test_visible_region_detection();
        integer p;
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        for (p = 0; p < (H_TOTAL * V_TOTAL); p++) begin
            @(posedge clk_50);
            if (p < (H_VISIBLE * V_VISIBLE) && dut.vidon !== 1) 
                $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: vidon should be asserted in visible region");
            if (p >= (H_VISIBLE * V_VISIBLE) && dut.vidon !== 0) 
                $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] FAIL: vidon should be deasserted outside visible region");
        end
    endtask

    // Task to test LED status output
    task test_led_status_output();
        @(posedge reset_n);
        #(CLK_PERIOD * 2); // Allow time for DUT to stabilize
        if (LEDR[8:0] !== SW[8:0]) 
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR should mirror SW");
        if (LEDR[9] !== reset_n) 
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] FAIL: LEDR[9] should reflect reset_n");
    endtask

endmodule
