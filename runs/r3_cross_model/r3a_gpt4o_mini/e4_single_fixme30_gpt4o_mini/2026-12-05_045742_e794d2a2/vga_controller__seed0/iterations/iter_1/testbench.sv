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
        #5 reset_n = 1; // Release reset after 5 time units
        #5 reset_n = 0; // Assert reset
        #5 reset_n = 1; // Release reset

        // Wait for a few clock cycles to stabilize
        #(10 * CLK_PERIOD);

        // Test horizontal counter behavior
        test_horizontal_counter();

        // Test vertical counter behavior
        test_vertical_counter();

        // Test pixel output during blanking
        test_pixel_output_blanking();

        // Test pixel output during visible region
        test_pixel_output_visible();

        // Test read address generation
        test_read_addr_generation();

        // Test visible region detection
        test_visible_region_detection();

        // Test LED status output
        test_led_status_output();

        // If all tests pass
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to test horizontal counter behavior
    task test_horizontal_counter();
        integer i;
        // Check horizontal counter and VGA_HS behavior
        for (i = 0; i < H_TOTAL; i++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample VGA_HS immediately after the clock edge
            if (i < H_VISIBLE) begin
                if (VGA_HS !== 1) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during visible region.");
            end else if (i < (H_VISIBLE + H_FRONT_PORCH)) begin
                if (VGA_HS !== 1) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during front porch.");
            end else if (i < (H_VISIBLE + H_FRONT_PORCH + H_SYNC_PULSE)) begin
                if (VGA_HS !== 0) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be low during sync pulse.");
            end else if (i < H_TOTAL) begin
                if (VGA_HS !== 1) $fatal(1, "[REQ_HORIZONTAL_SYNC_TIMING] VGA_HS should be high during back porch.");
            end
        end
    endtask

    // Task to test vertical counter behavior
    task test_vertical_counter();
        integer j;
        // Check vertical counter and VGA_VS behavior
        for (j = 0; j < V_TOTAL; j++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample VGA_VS immediately after the clock edge
            if (j < V_VISIBLE) begin
                if (VGA_VS !== 1) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during visible region.");
            end else if (j < (V_VISIBLE + V_FRONT_PORCH)) begin
                if (VGA_VS !== 1) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during front porch.");
            end else if (j < (V_VISIBLE + V_FRONT_PORCH + V_SYNC_PULSE)) begin
                if (VGA_VS !== 0) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be low during sync pulse.");
            end else if (j < V_TOTAL) begin
                if (VGA_VS !== 1) $fatal(1, "[REQ_VERTICAL_SYNC_TIMING] VGA_VS should be high during back porch.");
            end
        end
    endtask

    // Task to test pixel output during blanking
    task test_pixel_output_blanking();
        integer k;
        // Check RGB outputs during blanking periods
        for (k = 0; k < (H_TOTAL * V_TOTAL); k++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample RGB outputs immediately after the clock edge
            if ((k % H_TOTAL) >= H_VISIBLE || (k / H_TOTAL) >= V_VISIBLE) begin
                if (VGA_R !== 0 || VGA_G !== 0 || VGA_B !== 0) 
                    $fatal(1, "[REQ_PIXEL_OUTPUT_BLANKING] RGB outputs should be black during blanking.");
            end
        end
    endtask

    // Task to test pixel output during visible region
    task test_pixel_output_visible();
        integer m;
        // Check RGB outputs during visible region
        for (m = 0; m < (H_VISIBLE * V_VISIBLE); m++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample RGB outputs immediately after the clock edge
            if (m < (H_VISIBLE * V_VISIBLE)) begin
                if (VGA_R !== 4'd10 || VGA_G !== 4'd10 || VGA_B !== 4'd10) 
                    $fatal(1, "[REQ_PIXEL_OUTPUT_VISIBLE] RGB outputs should reflect vid_data during visible region.");
            end
        end
    endtask

    // Task to test read address generation
    task test_read_addr_generation();
        integer n;
        // Check read_addr generation
        for (n = 0; n < (H_VISIBLE * V_VISIBLE); n++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample read_addr immediately after the clock edge
            if (n < (400 * 480)) begin
                if (read_addr !== (n % 400) / 10 + (n / 400) / 10 * 48) 
                    $fatal(1, "[REQ_READ_ADDR_GENERATION] read_addr should be calculated correctly.");
            end else begin
                if (read_addr !== 0) 
                    $fatal(1, "[REQ_READ_ADDR_GENERATION] read_addr should be 0 outside read area.");
            end
        end
    endtask

    // Task to test visible region detection
    task test_visible_region_detection();
        integer p;
        // Check vidon signal based on VGA_HS and VGA_VS
        for (p = 0; p < (H_TOTAL * V_TOTAL); p++) begin
            @(posedge clk_50);
            #1; // Wait for DUT to settle
            // Sample vidon immediately after the clock edge
            if (p < (H_VISIBLE * V_VISIBLE)) begin
                if (!(VGA_HS && VGA_VS)) 
                    $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be asserted in visible region.");
            end else begin
                if (VGA_HS && VGA_VS) 
                    $fatal(1, "[REQ_VISIBLE_REGION_DETECTION] vidon should be deasserted outside visible region.");
            end
        end
    endtask

    // Task to test LED status output
    task test_led_status_output();
        // Check LEDR output
        @(posedge clk_50);
        #1; // Wait for DUT to settle
        // Sample LEDR immediately after the clock edge
        SW = 9'b101010101; // Test switch pattern
        if (LEDR[8:0] !== SW) 
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] LEDR should mirror SW.");
        if (LEDR[9] !== reset_n) 
            $fatal(1, "[REQ_LED_STATUS_OUTPUT] LEDR[9] should reflect reset_n.");
    endtask

endmodule
